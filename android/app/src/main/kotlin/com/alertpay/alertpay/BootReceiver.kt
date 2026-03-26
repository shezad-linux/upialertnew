package com.alertpay.alertpay

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

/**
 * BootReceiver listens for device boot completion and starts the AlertPay
 * foreground service to resume payment monitoring automatically.
 */
class BootReceiver : BroadcastReceiver() {
    companion object {
        private const val TAG = "AlertPayBootReceiver"
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED ||
            intent.action == "android.intent.action.QUICKBOOT_POWERON" ||
            intent.action == "com.htc.intent.action.QUICKBOOT_POWERON") {
            
            Log.i(TAG, "Boot completed, starting AlertPay...")
            
            // Launch the main activity which will initialize the foreground service
            val launchIntent = context.packageManager.getLaunchIntentForPackage(context.packageName)
            launchIntent?.let {
                it.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                context.startActivity(it)
                Log.i(TAG, "AlertPay launched successfully after boot")
            } ?: run {
                Log.e(TAG, "Could not get launch intent for package")
            }
        }
    }
}
