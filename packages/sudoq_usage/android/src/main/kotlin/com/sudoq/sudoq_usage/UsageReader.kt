package com.sudoq.sudoq_usage

import android.app.AppOpsManager
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Process
import android.provider.Settings

/**
 * KOTLIN BRIDGE: everything that touches Android's usage statistics.
 *
 *  - [hasAccess]    is "Usage access" switched on for suDOq?
 *  - [openSettings] opens the screen where the user switches it on
 *  - [read]         per app: foreground time and number of times opened;
 *                   plus how often the phone was unlocked
 *  - [hourly]       foreground time split into one-hour slices
 *
 * Both [read] and [hourly] are built on [scan], which walks through
 * Android's usage events once and reports each stretch of time an app
 * spent on screen.
 */
object UsageReader {
    // Event type numbers from android.app.usage.UsageEvents.Event.
    private const val ACTIVITY_RESUMED = 1 // app came to the front
    private const val ACTIVITY_PAUSED = 2 // app left the front
    private const val SCREEN_NON_INTERACTIVE = 16 // screen turned off
    private const val KEYGUARD_HIDDEN = 18 // phone was unlocked
    private const val DEVICE_SHUTDOWN = 26

    private const val HOUR_MS = 3_600_000L

    fun hasAccess(context: Context): Boolean {
        val appOps = context.getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        val mode =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                appOps.unsafeCheckOpNoThrow(
                    AppOpsManager.OPSTR_GET_USAGE_STATS,
                    Process.myUid(),
                    context.packageName
                )
            } else {
                @Suppress("DEPRECATION")
                appOps.checkOpNoThrow(
                    AppOpsManager.OPSTR_GET_USAGE_STATS,
                    Process.myUid(),
                    context.packageName
                )
            }
        if (mode == AppOpsManager.MODE_DEFAULT) {
            return context.checkCallingOrSelfPermission(
                android.Manifest.permission.PACKAGE_USAGE_STATS
            ) == PackageManager.PERMISSION_GRANTED
        }
        return mode == AppOpsManager.MODE_ALLOWED
    }

    fun openSettings(context: Context) {
        val direct =
            Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS)
                .setData(Uri.parse("package:${context.packageName}"))
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        try {
            // Some phones jump straight to suDOq's own switch.
            context.startActivity(direct)
        } catch (e: Exception) {
            // Others only accept the general list of apps.
            context.startActivity(
                Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS)
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            )
        }
    }

    /**
     * Usage between [start] and [end] (milliseconds since 1970).
     *
     * Returns:
     *  - "eventCount": how many usage events Android returned. 0 means
     *    Android had no data for this period, which is different from
     *    "every app was used for 0 minutes".
     *  - "usageMs":  package name -> milliseconds in the foreground
     *  - "launches": package name -> how many times it was opened
     *  - "unlocks":  how many times the phone was unlocked
     */
    fun read(
        context: Context,
        start: Long,
        end: Long
    ): Map<String, Any> {
        val totals = HashMap<String, Long>()
        val launches = HashMap<String, Int>()
        var unlocks = 0

        val eventCount =
            scan(
                context,
                start,
                end,
                onInterval = { pkg, from, to ->
                    totals[pkg] = (totals[pkg] ?: 0L) + (to - from)
                },
                onLaunch = { pkg -> launches[pkg] = (launches[pkg] ?: 0) + 1 },
                onUnlock = { unlocks++ }
            )

        return mapOf(
            "eventCount" to eventCount,
            "usageMs" to totals,
            "launches" to launches,
            "unlocks" to unlocks
        )
    }

    /**
     * Foreground milliseconds in each one-hour slice after [start].
     *
     * [include] limits the count to those packages; null counts all.
     * The list has one entry per started hour between [start] and [end].
     */
    fun hourly(
        context: Context,
        start: Long,
        end: Long,
        include: Set<String>?
    ): List<Long> {
        val sliceCount = (((end - start) + HOUR_MS - 1) / HOUR_MS).toInt().coerceIn(1, 48)
        val slices = LongArray(sliceCount)

        scan(
            context,
            start,
            end,
            onInterval = { pkg, from, to ->
                if (include == null || include.contains(pkg)) {
                    // A stretch can cross an hour boundary: split it.
                    var cursor = from
                    while (cursor < to) {
                        val index = ((cursor - start) / HOUR_MS).toInt()
                        if (index >= sliceCount) break
                        val sliceEnd = start + (index + 1) * HOUR_MS
                        val until = minOf(to, sliceEnd)
                        slices[index] += until - cursor
                        cursor = until
                    }
                }
            }
        )
        return slices.toList()
    }

    /**
     * Walks through the usage events between [start] and [end] once.
     *
     * Calls [onInterval] for every stretch an app spent in the
     * foreground, [onLaunch] each time a different app comes to the
     * front, and [onUnlock] each time the phone is unlocked.
     * Returns the number of events Android delivered.
     */
    private fun scan(
        context: Context,
        start: Long,
        end: Long,
        onInterval: (pkg: String, from: Long, to: Long) -> Unit,
        onLaunch: (pkg: String) -> Unit = {},
        onUnlock: () -> Unit = {}
    ): Int {
        val manager =
            context.getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val events = manager.queryEvents(start, end)
        val event = UsageEvents.Event()

        val openedAt = HashMap<String, Long>() // apps currently in front
        val seen = HashSet<String>() // apps that had any event
        var lastResumed: String? = null
        var eventCount = 0

        fun report(
            pkg: String,
            from: Long,
            to: Long
        ) {
            if (to > from) onInterval(pkg, from, to)
        }

        fun closeAll(at: Long) {
            for ((pkg, opened) in openedAt) report(pkg, opened, at)
            openedAt.clear()
        }

        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            eventCount++
            val time = event.timeStamp

            when (event.eventType) {
                ACTIVITY_RESUMED -> {
                    val pkg = event.packageName ?: continue
                    seen.add(pkg)
                    if (!openedAt.containsKey(pkg)) openedAt[pkg] = time
                    // Moving between screens of the same app is not a
                    // new launch; coming from another app is.
                    if (lastResumed != pkg) onLaunch(pkg)
                    lastResumed = pkg
                }

                ACTIVITY_PAUSED -> {
                    val pkg = event.packageName ?: continue
                    val opened = openedAt.remove(pkg)
                    if (opened != null) {
                        report(pkg, opened, time)
                    } else if (seen.add(pkg)) {
                        // First thing we see is the app leaving the front,
                        // so it was already open when the period started.
                        report(pkg, start, time)
                    }
                }

                // Nothing is "in the foreground" while the screen is off.
                SCREEN_NON_INTERACTIVE, DEVICE_SHUTDOWN -> {
                    closeAll(time)
                    lastResumed = null
                }

                KEYGUARD_HIDDEN -> onUnlock()
            }
        }

        // Apps still in front when the period ends.
        closeAll(end)
        return eventCount
    }
}
