package com.creative.tools.network

import android.util.Log
import io.reactivex.rxjava3.exceptions.UndeliverableException
import io.reactivex.rxjava3.plugins.RxJavaPlugins

/**
 * Keeps a late error from a cancelled scan out of the host app's crash path.
 *
 * A disposed RxJava emitter treats its two terminal signals very differently:
 * `onSuccess` is dropped silently, but `onError` falls through to
 * [RxJavaPlugins.onError]. With no handler set that hands the error to the
 * calling thread's [Thread.UncaughtExceptionHandler] — on Android, the one that
 * kills the process. It arrives on an Rx scheduler thread, so there is nothing
 * above it to catch anything.
 *
 * Cancelling a scan is precisely when it happens. The native tests keep running
 * after their subscription is disposed, and cancelling closes their sockets —
 * which makes them fail. So a cancelled scan whose speed test then errors is
 * fatal by construction, which is why it never showed up in testing: normal
 * testing cancels a scan that is working.
 *
 * The emitters we own use `tryOnError` and cannot reach this path. The
 * [io.reactivex.rxjava3.core.SingleObserver] subclasses under `tests/` still
 * can — a raw observer has no `tryOnError` — so this stays as the backstop for
 * them until they track their own disposal.
 */
internal object RxUndeliverableErrors {

    /**
     * Installs a handler that logs undeliverable errors instead of letting them
     * reach the uncaught handler, but only if the host app has not set one of
     * its own.
     *
     * The handler is process-global, so overwriting an app's would silently
     * swallow errors its crash reporting depends on. An app that wants
     * different behaviour installs its own and we leave it alone.
     *
     * Idempotent: once ours is in place [RxJavaPlugins.getErrorHandler] is no
     * longer null, so a second call is the same no-op as finding the app's.
     */
    fun installIfAbsent() {
        if (RxJavaPlugins.getErrorHandler() != null) return
        RxJavaPlugins.setErrorHandler { error ->
            // UndeliverableException is only the wrapper Rx adds on the way out;
            // the cause is what actually failed.
            val cause = (error as? UndeliverableException)?.cause ?: error
            Log.w(TAG, "undeliverable error from a cancelled or finished scan", cause)
        }
    }
}
