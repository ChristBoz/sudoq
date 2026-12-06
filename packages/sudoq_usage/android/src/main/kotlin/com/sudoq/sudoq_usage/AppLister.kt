package com.sudoq.sudoq_usage

import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.os.Build
import java.io.ByteArrayOutputStream

/**
 * KOTLIN BRIDGE: information about the apps installed on the phone.
 *
 *  - [list] the apps the user could monitor (name, package, category)
 *  - [icon] an app's icon as a PNG image
 *
 * Only apps with a launcher icon are returned (no system services), and
 * suDOq itself is left out.
 */
object AppLister {
    fun list(context: Context): List<Map<String, Any?>> {
        val pm = context.packageManager
        val launcher = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)

        // Home-screen apps are not something the user "uses": leave them out.
        val homeApps = HashSet<String>()
        val home = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
        for (info in pm.queryIntentActivities(home, 0)) {
            info.activityInfo?.packageName?.let { homeApps.add(it) }
        }

        val seen = HashSet<String>()
        val apps = ArrayList<Map<String, Any?>>()

        for (info in pm.queryIntentActivities(launcher, 0)) {
            val activity = info.activityInfo ?: continue
            val pkg = activity.packageName
            if (pkg == context.packageName || homeApps.contains(pkg)) continue
            if (!seen.add(pkg)) continue

            // Android's own category for the app (game, video, social...),
            // or -1 when the app did not declare one.
            val category =
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    activity.applicationInfo.category
                } else {
                    -1
                }

            apps.add(
                mapOf(
                    "package" to pkg,
                    "name" to activity.applicationInfo.loadLabel(pm).toString(),
                    "category" to category
                )
            )
        }
        return apps
    }

    /** The icon of [pkg] drawn into a square PNG, or null if not found. */
    fun icon(
        context: Context,
        pkg: String,
        sizePx: Int
    ): ByteArray? {
        val drawable =
            try {
                context.packageManager.getApplicationIcon(pkg)
            } catch (e: PackageManager.NameNotFoundException) {
                return null
            }
        val size = sizePx.coerceIn(24, 256)
        val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        drawable.setBounds(0, 0, size, size)
        drawable.draw(canvas)

        val out = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.PNG, 100, out)
        bitmap.recycle()
        return out.toByteArray()
    }
}
