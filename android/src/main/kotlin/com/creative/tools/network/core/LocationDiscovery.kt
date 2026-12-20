package com.creative.tools.network.core

import com.creative.tools.network.NetworkScanException
import com.google.android.gms.location.FusedLocationProviderClient
import io.reactivex.rxjava3.core.Single
import io.reactivex.rxjava3.core.SingleObserver

internal class LocationDiscovery(private val fusedLocationClient: FusedLocationProviderClient) :
    Single<Location>() {

    override fun subscribeActual(observer: SingleObserver<in Location>) {
        try {
            fusedLocationClient.lastLocation.apply {
                addOnSuccessListener {
                    if (it == null || it.latitude == .0 && it.longitude == .0)
                        observer.onError(NetworkScanException("location not available or null island"))
                    else
                        observer.onSuccess(Location(it.latitude.toFloat(), it.longitude.toFloat()))
                }
                addOnFailureListener {
                    observer.onError(NetworkScanException("location not available"))
                }
            }
        } catch (exception: SecurityException) {
            observer.onError(NetworkScanException(exception))
        }
    }
}