package com.example

import android.app.Application
import coil.ImageLoader
import coil.ImageLoaderFactory
import com.example.core.network.ErrorReportQueueManager
import com.example.core.network.RetrofitProvider
import com.example.core.network.RihlaCookieJar
import com.example.core.security.EncryptedSessionStore
import com.example.core.security.SessionStorage
import com.example.data.remote.RihlaApiService
import com.example.data.repository.RihlaRepository
import com.example.data.repository.RihlaRepositoryImpl

class AppContainer(application: Application) {
    val sessionStorage: SessionStorage = EncryptedSessionStore(application)
    val errorReportQueue: ErrorReportQueueManager = ErrorReportQueueManager(application)
    val cookieJar: RihlaCookieJar = RihlaCookieJar(sessionStorage)
    private val moshi = RetrofitProvider.createMoshi()
    private val okHttpClient = RetrofitProvider.createOkHttpClient(cookieJar, sessionStorage)
    val mediaOkHttpClient = RetrofitProvider.createMediaOkHttpClient(cookieJar)
    private val retrofit = RetrofitProvider.createRetrofit(okHttpClient, moshi)
    private val apiService: RihlaApiService = retrofit.create(RihlaApiService::class.java)

    val repository: RihlaRepository = RihlaRepositoryImpl(
        api = apiService,
        sessionStorage = sessionStorage,
        cookieJar = cookieJar,
    )
}

class RihlaApplication : Application(), ImageLoaderFactory {
    lateinit var container: AppContainer
        private set

    override fun onCreate() {
        super.onCreate()
        container = AppContainer(this)
    }

    override fun newImageLoader(): ImageLoader =
        ImageLoader.Builder(this)
            .okHttpClient(container.mediaOkHttpClient)
            .crossfade(true)
            .build()
}
