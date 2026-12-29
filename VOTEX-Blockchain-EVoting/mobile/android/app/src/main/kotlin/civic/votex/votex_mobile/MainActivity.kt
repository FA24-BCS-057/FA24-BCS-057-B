package civic.votex.votex_mobile

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.hardware.biometrics.BiometricManager
import android.hardware.biometrics.BiometricPrompt
import android.os.Build
import android.os.CancellationSignal
import android.provider.MediaStore
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream

class MainActivity : FlutterActivity() {
    companion object {
        private const val BIOMETRIC_CHANNEL = "civic.votex/biometrics"
        private const val CAMERA_CHANNEL = "civic.votex/camera"
        private const val REQ_CAMERA_PERM = 9101
        private const val REQ_SELFIE_CAPTURE = 9102
        private const val REQ_DOC_PICK = 9103
        private const val REQ_DOC_CAMERA = 9104
    }

    private var pendingCameraResult: MethodChannel.Result? = null
    private var pendingCameraAction: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // 1. Native Android Hardware Biometrics Channel (NEVER accesses raw fingerprint images!)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, BIOMETRIC_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "checkAvailability" -> handleCheckBiometrics(result)
                    "authenticate" -> {
                        val title = call.argument<String>("title") ?: "VOTEX Biometric Verification"
                        val subtitle = call.argument<String>("subtitle")
                            ?: "Confirm your identity using device biometrics"
                        handleAuthenticate(title, subtitle, result)
                    }
                    else -> result.notImplemented()
                }
            }

        // 2. Native Android Live Camera & Private Document Picker Channel
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CAMERA_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "captureLiveSelfie" -> {
                        pendingCameraResult = result
                        pendingCameraAction = "selfie"
                        requestCameraAndLaunch()
                    }
                    "captureDocumentPhoto" -> {
                        pendingCameraResult = result
                        pendingCameraAction = "doc_camera"
                        requestCameraAndLaunch()
                    }
                    "pickDocumentImage" -> {
                        pendingCameraResult = result
                        val intent = Intent(Intent.ACTION_GET_CONTENT).apply {
                            type = "image/*"
                            addCategory(Intent.CATEGORY_OPENABLE)
                        }
                        try {
                            startActivityForResult(
                                Intent.createChooser(intent, "Select Identity Document Image"),
                                REQ_DOC_PICK
                            )
                        } catch (e: Exception) {
                            pendingCameraResult = null
                            result.error("PICKER_ERROR", e.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun handleCheckBiometrics(result: MethodChannel.Result) {
        val methods = mutableListOf<String>()
        val pm = packageManager
        if (pm.hasSystemFeature(PackageManager.FEATURE_FINGERPRINT)) {
            methods.add("fingerprint")
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q &&
            pm.hasSystemFeature(PackageManager.FEATURE_FACE)
        ) {
            methods.add("face_id")
        }

        var available = false
        var statusMessage = "Device biometric hardware not available."

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val bm = getSystemService(BiometricManager::class.java)
            val canAuth = bm?.canAuthenticate() ?: BiometricManager.BIOMETRIC_ERROR_NO_HARDWARE
            when (canAuth) {
                BiometricManager.BIOMETRIC_SUCCESS -> {
                    available = true
                    statusMessage = "Hardware biometric authentication ready."
                }
                BiometricManager.BIOMETRIC_ERROR_NONE_ENROLLED -> {
                    available = false
                    statusMessage = "No fingerprint or face enrolled in Android Settings."
                }
                else -> {
                    available = false
                    statusMessage = "No compatible biometric hardware detected."
                }
            }
        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P && methods.isNotEmpty()) {
            available = true
            statusMessage = "Android BiometricPrompt supported."
        }

        result.success(
            mapOf(
                "available" to available,
                "methods" to methods,
                "primaryMethod" to (methods.firstOrNull() ?: "none"),
                "platform" to "android",
                "message" to statusMessage
            )
        )
    }

    private fun handleAuthenticate(title: String, subtitle: String, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) {
            result.success(
                mapOf(
                    "authenticated" to false,
                    "errorCode" to "UNSUPPORTED_OS",
                    "message" to "BiometricPrompt requires Android 9 (API 28) or newer."
                )
            )
            return
        }

        val cancellationSignal = CancellationSignal()
        val prompt = BiometricPrompt.Builder(this)
            .setTitle(title)
            .setSubtitle(subtitle)
            .setDescription("Protects your VOTEX session and ballot submission locally.")
            .setNegativeButton("Use Fallback", mainExecutor) { _, _ ->
                result.success(
                    mapOf(
                        "authenticated" to false,
                        "errorCode" to "USER_CANCELLED",
                        "message" to "Biometric prompt dismissed by user."
                    )
                )
            }
            .build()

        prompt.authenticate(
            cancellationSignal,
            mainExecutor,
            object : BiometricPrompt.AuthenticationCallback() {
                override fun onAuthenticationSucceeded(authResult: BiometricPrompt.AuthenticationResult?) {
                    result.success(
                        mapOf(
                            "authenticated" to true,
                            "method" to "fingerprint",
                            "message" to "Authenticated via Android hardware biometrics."
                        )
                    )
                }

                override fun onAuthenticationError(errorCode: Int, errString: CharSequence?) {
                    result.success(
                        mapOf(
                            "authenticated" to false,
                            "errorCode" to "AUTH_ERROR_$errorCode",
                            "message" to (errString?.toString() ?: "Biometric authentication failed.")
                        )
                    )
                }

                override fun onAuthenticationFailed() {
                    // System keeps prompt open for retry until lockout or cancellation
                }
            }
        )
    }

    private fun requestCameraAndLaunch() {
        val granted = ContextCompat.checkSelfPermission(this, Manifest.permission.CAMERA) ==
            PackageManager.PERMISSION_GRANTED
        if (!granted) {
            ActivityCompat.requestPermissions(this, arrayOf(Manifest.permission.CAMERA), REQ_CAMERA_PERM)
            return
        }
        launchCameraIntent()
    }

    private fun launchCameraIntent() {
        val action = pendingCameraAction
        val intent = Intent(MediaStore.ACTION_IMAGE_CAPTURE)
        if (action == "selfie") {
            intent.putExtra("android.intent.extras.CAMERA_FACING", 1)
            intent.putExtra("android.intent.extras.LENS_FACING_FRONT", 1)
            intent.putExtra("android.intent.extra.USE_FRONT_CAMERA", true)
        }
        try {
            startActivityForResult(
                intent,
                if (action == "selfie") REQ_SELFIE_CAPTURE else REQ_DOC_CAMERA
            )
        } catch (e: Exception) {
            pendingCameraResult?.error("CAMERA_UNAVAILABLE", e.message ?: "No camera app available.", null)
            pendingCameraResult = null
            pendingCameraAction = null
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQ_CAMERA_PERM) {
            if (grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED) {
                launchCameraIntent()
            } else {
                pendingCameraResult?.error(
                    "CAMERA_PERMISSION_DENIED",
                    "Camera permission is required for live facial verification.",
                    null
                )
                pendingCameraResult = null
                pendingCameraAction = null
            }
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        val callback = pendingCameraResult ?: return
        if (requestCode != REQ_SELFIE_CAPTURE && requestCode != REQ_DOC_CAMERA && requestCode != REQ_DOC_PICK) {
            return
        }
        pendingCameraResult = null
        pendingCameraAction = null

        if (resultCode != Activity.RESULT_OK || data == null) {
            callback.error("CAPTURE_CANCELLED", "Capture was cancelled.", null)
            return
        }

        try {
            if (requestCode == REQ_SELFIE_CAPTURE || requestCode == REQ_DOC_CAMERA) {
                @Suppress("DEPRECATION")
                val bitmap = data.extras?.get("data") as? Bitmap
                if (bitmap == null) {
                    callback.error("EMPTY_CAPTURE", "No image frame returned by camera.", null)
                    return
                }
                val stream = ByteArrayOutputStream()
                bitmap.compress(Bitmap.CompressFormat.JPEG, 88, stream)
                callback.success(
                    mapOf(
                        "bytes" to stream.toByteArray(),
                        "mimeType" to "image/jpeg",
                        "captureSource" to "live_camera"
                    )
                )
            } else if (requestCode == REQ_DOC_PICK) {
                val uri = data.data
                if (uri == null) {
                    callback.error("EMPTY_PICK", "No document selected.", null)
                    return
                }
                val inputStream = contentResolver.openInputStream(uri)
                val decoded = BitmapFactory.decodeStream(inputStream)
                inputStream?.close()
                if (decoded == null) {
                    callback.error("INVALID_IMAGE", "Selected file is not a readable image.", null)
                    return
                }
                val stream = ByteArrayOutputStream()
                decoded.compress(Bitmap.CompressFormat.JPEG, 86, stream)
                callback.success(
                    mapOf(
                        "bytes" to stream.toByteArray(),
                        "mimeType" to "image/jpeg",
                        "captureSource" to "document_picker"
                    )
                )
            }
        } catch (e: Exception) {
            callback.error("IMAGE_PROCESSING_ERROR", e.message, null)
        }
    }
}
