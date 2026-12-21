package com.creative.tools.network.core

import android.location.Geocoder
import android.util.Log
import com.creative.tools.network.NetworkScanException
import com.creative.tools.network.TAG
import io.reactivex.rxjava3.core.Single
import io.reactivex.rxjava3.core.SingleObserver

internal class ReverseGeocode(
    private val geocoder: Geocoder,
    private val location: Location
) : Single<LocationInfo>() {

    override fun subscribeActual(observer: SingleObserver<in LocationInfo>) {
        try {
            @Suppress("DEPRECATION")
            val addresses = geocoder.getFromLocation(
                location.latitude.toDouble(),
                location.longitude.toDouble(),
                1
            )
            val first = addresses?.firstOrNull()
            if (first == null) {
                Log.d(TAG, "reverse geocode returned no address")
                observer.onSuccess(LocationInfo(location = location))
            } else {
                observer.onSuccess(
                    LocationInfo(
                        location = location,
                        country = first.countryName,
                        region = first.adminArea
                    )
                )
            }
        } catch (e: Exception) {
            Log.d(TAG, "reverse geocode failed: ${e.message}")
            observer.onError(NetworkScanException(e))
        }
    }
}
