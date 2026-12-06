package com.sudoq.sudoq_usage

import android.content.Context
import java.util.Calendar
import org.json.JSONObject

/**
 * KOTLIN BRIDGE: what the blocker needs to know, saved on the phone so
 * the blocker keeps working while the Flutter app is closed.
 *
 * Flutter decides the content (which apps, which goals, focus mode) and
 * sends it as JSON through "configureBlocker". Kotlin only stores and
 * reads it.
 *
 * JSON shape:
 * {
 *   "enabled": true,
 *   "historyStartMs": 1731600000000 or 0,
 *   "apps": { "com.instagram.android": { "limitSeconds": 2700, "extraSeconds": 0 } },
 *   "focus": {
 *     "scheduleEnabled": true,
 *     "startMinute": 540, "endMinute": 1020,      // minutes after midnight
 *     "days": [1,2,3,4,5],                        // 1 = Monday ... 7 = Sunday
 *     "apps": ["com.instagram.android"],
 *     "sessionUntilMs": 0                         // a manual session, or 0
 *   }
 * }
 */
class BlockerConfig(
    val enabled: Boolean,
    /** Usage before this moment is ignored (set when history is deleted). */
    val historyStartMs: Long,
    /** Package name -> its daily limit. */
    val apps: Map<String, Rule>,
    val focus: Focus
) {
    class Rule(
        /** Daily limit in seconds. */
        val limitSeconds: Int,
        /** Demo-mode simulated time in seconds, added to the measured usage. */
        val extraSeconds: Int
    )

    /** Focus mode: chosen apps are blocked during a time window. */
    class Focus(
        val scheduleEnabled: Boolean,
        val startMinute: Int,
        val endMinute: Int,
        val days: Set<Int>,
        val apps: Set<String>,
        val sessionUntilMs: Long
    ) {
        /**
         * True while focus mode applies: a manual session is running, or
         * the schedule covers this moment. The same rule exists in Dart
         * (lib/logic/focus_logic.dart) for showing the status on screen.
         */
        fun isActive(now: Long): Boolean {
            if (apps.isEmpty()) return false
            if (sessionUntilMs > now) return true
            if (!scheduleEnabled || startMinute == endMinute) return false

            val calendar = Calendar.getInstance().apply { timeInMillis = now }
            val minute =
                calendar.get(Calendar.HOUR_OF_DAY) * 60 + calendar.get(Calendar.MINUTE)
            // Calendar: Sunday = 1 ... Saturday = 7. Ours: Monday = 1 ... Sunday = 7.
            val today = (calendar.get(Calendar.DAY_OF_WEEK) + 5) % 7 + 1
            val yesterday = if (today == 1) 7 else today - 1

            return if (startMinute < endMinute) {
                days.contains(today) && minute >= startMinute && minute < endMinute
            } else {
                // The window passes midnight, e.g. 22:00 to 07:00.
                (days.contains(today) && minute >= startMinute) ||
                    (days.contains(yesterday) && minute < endMinute)
            }
        }
    }

    /** True when there is nothing to watch for. */
    val isIdle: Boolean
        get() = !enabled || (apps.isEmpty() && focus.apps.isEmpty())

    companion object {
        private const val PREFS = "sudoq_blocker"
        private const val KEY = "config"

        private val OFF =
            BlockerConfig(
                false,
                0L,
                emptyMap(),
                Focus(false, 0, 0, emptySet(), emptySet(), 0L)
            )

        @Volatile
        private var cached: BlockerConfig? = null

        fun save(
            context: Context,
            json: String
        ) {
            context
                .getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .edit()
                .putString(KEY, json)
                .apply()
            cached = parse(json)
        }

        fun load(context: Context): BlockerConfig {
            cached?.let { return it }
            val json =
                context
                    .getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                    .getString(KEY, null)
            val config = parse(json)
            cached = config
            return config
        }

        private fun parse(json: String?): BlockerConfig {
            if (json == null) return OFF
            return try {
                val root = JSONObject(json)

                val apps = HashMap<String, Rule>()
                val list = root.optJSONObject("apps")
                if (list != null) {
                    for (pkg in list.keys()) {
                        val rule = list.getJSONObject(pkg)
                        val limit = rule.optInt("limitSeconds", 0)
                        if (limit > 0) apps[pkg] = Rule(limit, rule.optInt("extraSeconds", 0))
                    }
                }

                val focusJson = root.optJSONObject("focus")
                val focus =
                    if (focusJson == null) {
                        OFF.focus
                    } else {
                        val days = HashSet<Int>()
                        focusJson.optJSONArray("days")?.let { array ->
                            for (i in 0 until array.length()) days.add(array.getInt(i))
                        }
                        val focusApps = HashSet<String>()
                        focusJson.optJSONArray("apps")?.let { array ->
                            for (i in 0 until array.length()) focusApps.add(array.getString(i))
                        }
                        Focus(
                            scheduleEnabled = focusJson.optBoolean("scheduleEnabled", false),
                            startMinute = focusJson.optInt("startMinute", 0),
                            endMinute = focusJson.optInt("endMinute", 0),
                            days = days,
                            apps = focusApps,
                            sessionUntilMs = focusJson.optLong("sessionUntilMs", 0L)
                        )
                    }

                BlockerConfig(
                    enabled = root.optBoolean("enabled", false),
                    historyStartMs = root.optLong("historyStartMs", 0L),
                    apps = apps,
                    focus = focus
                )
            } catch (e: Exception) {
                OFF
            }
        }
    }
}

/**
 * What the blocker and the Flutter app tell each other while both are
 * running. Kept in memory only.
 */
object BlockerState {
    /** The app that was just blocked; Flutter shows the puzzle for it. */
    @Volatile
    var pendingGate: String? = null

    /** Why it was blocked: "limit" (daily goal reached) or "focus". */
    @Volatile
    var pendingReason: String = "limit"

    /**
     * The app whose puzzle was solved. It stays usable until the user
     * leaves it; opening it again asks for a new puzzle.
     */
    @Volatile
    var passedPackage: String? = null
}
