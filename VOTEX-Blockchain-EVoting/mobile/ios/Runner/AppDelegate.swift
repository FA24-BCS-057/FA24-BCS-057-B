import Flutter
import LocalAuthentication
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
  private var pendingMediaResult: FlutterResult?
  private var pendingCaptureSource: String = "live_camera"

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)

    if let controller = window?.rootViewController as? FlutterViewController {
      let bioChannel = FlutterMethodChannel(name: "civic.votex/biometrics", binaryMessenger: controller.binaryMessenger)
      bioChannel.setMethodCallHandler { [weak self] call, result in
        if call.method == "checkAvailability" {
          self?.handleCheckBiometrics(result: result)
        } else if call.method == "authenticate" {
          let args = call.arguments as? [String: Any]
          let subtitle = (args?["subtitle"] as? String) ?? "Confirm your VOTEX identity"
          self?.handleAuthenticate(reason: subtitle, result: result)
        } else {
          result(FlutterMethodNotImplemented)
        }
      }

      let camChannel = FlutterMethodChannel(name: "civic.votex/camera", binaryMessenger: controller.binaryMessenger)
      camChannel.setMethodCallHandler { [weak self] call, result in
        guard let self = self else { return }
        if call.method == "captureLiveSelfie" {
          self.launchPicker(controller: controller, useCamera: true, front: true, source: "live_camera", result: result)
        } else if call.method == "captureDocumentPhoto" {
          self.launchPicker(controller: controller, useCamera: true, front: false, source: "live_camera", result: result)
        } else if call.method == "pickDocumentImage" {
          self.launchPicker(controller: controller, useCamera: false, front: false, source: "document_picker", result: result)
        } else {
          result(FlutterMethodNotImplemented)
        }
      }
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  private func handleCheckBiometrics(result: @escaping FlutterResult) {
    let ctx = LAContext()
    var err: NSError?
    let available = ctx.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &err)
    var primary = "none"
    var methods: [String] = []
    if available {
      switch ctx.biometryType {
      case .faceID:
        primary = "face_id"
        methods = ["face_id"]
      case .touchID:
        primary = "touch_id"
        methods = ["touch_id"]
      default:
        break
      }
    }
    result([
      "available": available,
      "methods": methods,
      "primaryMethod": primary,
      "platform": "ios",
      "message": available ? "Apple Face ID / Touch ID ready." : (err?.localizedDescription ?? "Biometrics unavailable.")
    ])
  }

  private func handleAuthenticate(reason: String, result: @escaping FlutterResult) {
    let ctx = LAContext()
    var err: NSError?
    guard ctx.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &err) else {
      result([
        "authenticated": false,
        "errorCode": "UNAVAILABLE",
        "message": err?.localizedDescription ?? "Device biometrics unavailable."
      ])
      return
    }
    let method = ctx.biometryType == .faceID ? "face_id" : "touch_id"
    ctx.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: reason) { ok, evalErr in
      DispatchQueue.main.async {
        result([
          "authenticated": ok,
          "method": method,
          "message": ok ? "Authenticated via Apple biometrics." : (evalErr?.localizedDescription ?? "Authentication failed.")
        ])
      }
    }
  }

  private func launchPicker(
    controller: UIViewController,
    useCamera: Bool,
    front: Bool,
    source: String,
    result: @escaping FlutterResult
  ) {
    let picker = UIImagePickerController()
    picker.delegate = self
    if useCamera && UIImagePickerController.isSourceTypeAvailable(.camera) {
      picker.sourceType = .camera
      picker.cameraDevice = front ? .front : .rear
    } else if !useCamera {
      picker.sourceType = .photoLibrary
    } else {
      result(FlutterError(code: "CAMERA_UNAVAILABLE", message: "Camera hardware not available on this device.", details: nil))
      return
    }
    pendingMediaResult = result
    pendingCaptureSource = source
    controller.present(picker, animated: true)
  }

  func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
    picker.dismiss(animated: true)
    pendingMediaResult?(FlutterError(code: "CAPTURE_CANCELLED", message: "Capture cancelled.", details: nil))
    pendingMediaResult = nil
  }

  func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
    picker.dismiss(animated: true)
    guard let img = info[.originalImage] as? UIImage, let data = img.jpegData(compressionQuality: 0.86) else {
      pendingMediaResult?(FlutterError(code: "INVALID_IMAGE", message: "Could not encode image.", details: nil))
      pendingMediaResult = nil
      return
    }
    pendingMediaResult?([
      "bytes": FlutterStandardTypedData(bytes: data),
      "mimeType": "image/jpeg",
      "captureSource": pendingCaptureSource
    ])
    pendingMediaResult = nil
  }
}
