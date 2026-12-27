package com.example.core.network

import android.content.Context
import androidx.work.BackoffPolicy
import androidx.work.Constraints
import androidx.work.CoroutineWorker
import androidx.work.ExistingWorkPolicy
import androidx.work.NetworkType
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import com.example.RihlaApplication
import java.util.concurrent.TimeUnit

/**
 * Background worker that flushes deferred critical error reports to `POST app/error-reports`
 * once network connectivity is available (spec Section م2 & 12.5).
 */
class ErrorReportSyncWorker(
    appContext: Context,
    workerParams: WorkerParameters,
) : CoroutineWorker(appContext, workerParams) {

    override suspend fun doWork(): Result {
        val app = applicationContext as? RihlaApplication ?: return Result.success()
        val queue = app.container.errorReportQueue
        val repository = app.container.repository
        queue.flushPending { report ->
            repository.submitErrorReport(report) is ApiResult.Success
        }
        return if (queue.pendingCount() > 0) Result.retry() else Result.success()
    }
}

object ErrorReportSyncScheduler {
    private const val UNIQUE_WORK_NAME = "rihla_error_report_sync"

    fun schedule(context: Context) {
        runCatching {
            val constraints = Constraints.Builder()
                .setRequiredNetworkType(NetworkType.CONNECTED)
                .build()
            val request = OneTimeWorkRequestBuilder<ErrorReportSyncWorker>()
                .setConstraints(constraints)
                .setBackoffCriteria(BackoffPolicy.EXPONENTIAL, 30, TimeUnit.SECONDS)
                .build()
            WorkManager.getInstance(context.applicationContext)
                .enqueueUniqueWork(UNIQUE_WORK_NAME, ExistingWorkPolicy.KEEP, request)
        }
    }
}
