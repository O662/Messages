package com.example.messages

import android.database.ContentObserver
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.provider.ContactsContract
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject

class MainActivity : FlutterActivity() {

    private val CHANNEL       = "com.example.messages/sms"
    private val EVENT_CHANNEL = "com.example.messages/sms_changes"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getConversations" -> {
                        try {
                            result.success(getConversations())
                        } catch (e: Exception) {
                            result.error("SMS_ERROR", e.message, null)
                        }
                    }
                    "getMessages" -> {
                        val threadId = call.argument<String>("threadId")
                        if (threadId == null) {
                            result.error("INVALID_ARG", "threadId is required", null)
                        } else {
                            try {
                                result.success(getMessages(threadId))
                            } catch (e: Exception) {
                                result.error("SMS_ERROR", e.message, null)
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        // EventChannel: fires whenever SMS or MMS content changes
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                private val handler = Handler(Looper.getMainLooper())
                private var smsObserver: ContentObserver? = null
                private var mmsObserver: ContentObserver? = null

                override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                    smsObserver = object : ContentObserver(handler) {
                        override fun onChange(selfChange: Boolean) = events.success(null)
                    }
                    mmsObserver = object : ContentObserver(handler) {
                        override fun onChange(selfChange: Boolean) = events.success(null)
                    }
                    contentResolver.registerContentObserver(
                        Uri.parse("content://sms"), true, smsObserver!!
                    )
                    contentResolver.registerContentObserver(
                        Uri.parse("content://mms"), true, mmsObserver!!
                    )
                }

                override fun onCancel(arguments: Any?) {
                    smsObserver?.let { contentResolver.unregisterContentObserver(it) }
                    mmsObserver?.let { contentResolver.unregisterContentObserver(it) }
                    smsObserver = null
                    mmsObserver = null
                }
            })
    }

    private fun getConversations(): String {
        val smsByThread  = mutableMapOf<String, JSONObject>()
        val mmsByThread  = mutableMapOf<String, JSONObject>()

        // ── SMS threads ──────────────────────────────────────────────────────
        // content://sms uses the standard thread_id column universally.
        // Ordered by date DESC so the first hit per thread is the latest message.
        contentResolver.query(
            Uri.parse("content://sms"),
            arrayOf("thread_id", "address", "body", "date", "read"),
            null, null, "date DESC"
        )?.use { c ->
            val colThread  = c.getColumnIndex("thread_id")
            val colAddress = c.getColumnIndex("address")
            val colBody    = c.getColumnIndex("body")
            val colDate    = c.getColumnIndex("date")
            val colRead    = c.getColumnIndex("read")
            if (colThread < 0) return@use

            while (c.moveToNext()) {
                val threadId = c.getString(colThread) ?: continue
                if (smsByThread.containsKey(threadId)) continue  // keep only latest per thread

                val address = if (colAddress >= 0) c.getString(colAddress) ?: "" else ""
                val snippet = if (colBody >= 0) c.getString(colBody) ?: "" else ""
                val date    = if (colDate >= 0) c.getLong(colDate) else 0L
                val read    = if (colRead >= 0) c.getInt(colRead) else 1

                smsByThread[threadId] = JSONObject().apply {
                    put("thread_id", threadId)
                    put("address", address)
                    put("name", getContactName(address) ?: address)
                    put("snippet", snippet)
                    put("date", date)
                    put("read", read)
                }

                if (smsByThread.size >= 100) break  // enough to cover the top 60 after merge
            }
        }

        // ── MMS threads ──────────────────────────────────────────────────────
        // MMS dates are in seconds; multiply by 1000 to normalise to ms.
        contentResolver.query(
            Uri.parse("content://mms"),
            arrayOf("_id", "thread_id", "date", "read"),
            null, null, "date DESC"
        )?.use { c ->
            val colId     = c.getColumnIndex("_id")
            val colThread = c.getColumnIndex("thread_id")
            val colDate   = c.getColumnIndex("date")
            val colRead   = c.getColumnIndex("read")
            if (colThread < 0) return@use

            while (c.moveToNext()) {
                val threadId = c.getString(colThread) ?: continue
                if (mmsByThread.containsKey(threadId)) continue

                val mmsId   = if (colId >= 0) c.getLong(colId) else continue
                val date    = if (colDate >= 0) c.getLong(colDate) * 1000L else 0L
                val read    = if (colRead >= 0) c.getInt(colRead) else 1
                val address = getMmsAddress(mmsId)
                val snippet = getMmsText(mmsId) ?: ""

                mmsByThread[threadId] = JSONObject().apply {
                    put("thread_id", threadId)
                    put("address", address)
                    put("name", getContactName(address) ?: address)
                    put("snippet", snippet)
                    put("date", date)
                    put("read", read)
                }

                if (mmsByThread.size >= 100) break
            }
        }

        // ── Merge: for threads in both, keep the entry with the newer date ───
        val merged = mutableMapOf<String, JSONObject>()
        (smsByThread.keys + mmsByThread.keys).toSet().forEach { threadId ->
            val sms = smsByThread[threadId]
            val mms = mmsByThread[threadId]
            merged[threadId] = when {
                sms == null -> mms!!
                mms == null -> sms
                sms.getLong("date") >= mms.getLong("date") -> sms
                else -> mms
            }
        }

        val output = JSONArray()
        merged.values
            .sortedByDescending { it.getLong("date") }
            .take(60)
            .forEach { output.put(it) }
        return output.toString()
    }

    private fun getMmsAddress(mmsId: Long): String {
        return try {
            contentResolver.query(
                Uri.parse("content://mms/$mmsId/addr"),
                arrayOf("address"),
                "type = 137",  // PduHeaders.FROM
                null, null
            )?.use { c ->
                if (c.moveToFirst()) c.getString(0) ?: "" else ""
            } ?: ""
        } catch (e: Exception) { "" }
    }

    private fun getContactName(address: String): String? {
        if (address.isBlank()) return null
        return try {
            val uri = Uri.withAppendedPath(
                ContactsContract.PhoneLookup.CONTENT_FILTER_URI,
                Uri.encode(address)
            )
            contentResolver.query(
                uri,
                arrayOf(ContactsContract.PhoneLookup.DISPLAY_NAME),
                null, null, null
            )?.use { c ->
                if (c.moveToFirst()) c.getString(0) else null
            }
        } catch (e: Exception) { null }
    }

    private fun getMessages(threadId: String): String {
        val messages = mutableListOf<JSONObject>()

        // ── SMS ──────────────────────────────────────────────────────────────
        contentResolver.query(
            Uri.parse("content://sms"),
            arrayOf("_id", "body", "date", "type", "read", "status"),
            "thread_id = ?", arrayOf(threadId),
            "date ASC"
        )?.use { c ->
            while (c.moveToNext()) {
                val obj = JSONObject()
                obj.put("id",       c.getLong(c.getColumnIndexOrThrow("_id")).toString())
                obj.put("body",     c.getString(c.getColumnIndexOrThrow("body")) ?: "")
                obj.put("date",     c.getLong(c.getColumnIndexOrThrow("date")))
                obj.put("msg_type", c.getInt(c.getColumnIndexOrThrow("type")))   // 1=inbox 2=sent
                obj.put("read",     c.getInt(c.getColumnIndexOrThrow("read")))
                obj.put("status",   c.getInt(c.getColumnIndexOrThrow("status")))
                obj.put("protocol", "sms")
                obj.put("has_media", false)
                messages.add(obj)
            }
        }

        // ── MMS ──────────────────────────────────────────────────────────────
        contentResolver.query(
            Uri.parse("content://mms"),
            arrayOf("_id", "date", "msg_box", "read"),
            "thread_id = ?", arrayOf(threadId),
            "date ASC"
        )?.use { c ->
            while (c.moveToNext()) {
                val mmsId = c.getLong(c.getColumnIndexOrThrow("_id"))
                val obj = JSONObject()
                obj.put("id",       "mms_$mmsId")
                obj.put("body",     getMmsText(mmsId) ?: "")
                obj.put("date",     c.getLong(c.getColumnIndexOrThrow("date")) * 1000L)
                obj.put("msg_type", c.getInt(c.getColumnIndexOrThrow("msg_box")))
                obj.put("read",     c.getInt(c.getColumnIndexOrThrow("read")))
                obj.put("status",   0)
                obj.put("protocol", "mms")
                obj.put("has_media", hasMmsMedia(mmsId))
                messages.add(obj)
            }
        }

        messages.sortBy { it.getLong("date") }

        val result = JSONArray()
        messages.forEach { result.put(it) }
        return result.toString()
    }

    private fun getMmsText(mmsId: Long): String? {
        return try {
            contentResolver.query(
                Uri.parse("content://mms/$mmsId/part"),
                arrayOf("ct", "text"),
                "ct = ?", arrayOf("text/plain"), null
            )?.use { c ->
                if (c.moveToFirst()) c.getString(c.getColumnIndexOrThrow("text")) else null
            }
        } catch (e: Exception) { null }
    }

    private fun hasMmsMedia(mmsId: Long): Boolean {
        return try {
            contentResolver.query(
                Uri.parse("content://mms/$mmsId/part"),
                arrayOf("ct"),
                "ct != ? AND ct != ?",
                arrayOf("text/plain", "application/smil"), null
            )?.use { c -> c.count > 0 } ?: false
        } catch (e: Exception) { false }
    }
}
