import AVFoundation
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate, FlutterStreamHandler {
  private let methodChannelName = "bnen.live/audio"
  private let captureEventChannelName = "bnen.live/audio_capture"

  private var eventSink: FlutterEventSink?
  private var captureEngine: AVAudioEngine?
  private var captureConverter: AVAudioConverter?
  private let captureQueue = DispatchQueue(label: "bnen.live.capture")

  private var playbackEngine: AVAudioEngine?
  private var playerNode: AVAudioPlayerNode?
  private var playbackFormat: AVAudioFormat?
  private var currentPlaybackRate: Double = 24000
  private var currentVolume: Float = 1.0
  private let playbackQueue = DispatchQueue(label: "bnen.live.playback")

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let messenger = engineBridge.applicationRegistrar.messenger()
    let methodChannel = FlutterMethodChannel(name: methodChannelName, binaryMessenger: messenger)
    methodChannel.setMethodCallHandler { [weak self] call, result in
      self?.handleMethodCall(call, result: result)
    }

    let eventChannel = FlutterEventChannel(name: captureEventChannelName, binaryMessenger: messenger)
    eventChannel.setStreamHandler(self)
  }

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    eventSink = events
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    eventSink = nil
    stopCapture()
    return nil
  }

  private func handleMethodCall(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any]
    switch call.method {
    case "startCapture":
      do {
        try startCapture()
        result(true)
      } catch {
        result(
          FlutterError(
            code: "MIC_ERROR",
            message: "মাইক্রোফোন রেকর্ড শুরু করা যায়নি: \(error.localizedDescription)",
            details: nil
          )
        )
      }

    case "stopCapture":
      stopCapture()
      result(true)

    case "startPlayback":
      let rate = Double((args?["sampleRate"] as? Int) ?? 24000)
      playbackQueue.async { [weak self] in
        self?.ensurePlaybackEngine(sampleRate: rate)
      }
      result(true)

    case "writePcm":
      guard let typedData = args?["bytes"] as? FlutterStandardTypedData, !typedData.data.isEmpty else {
        result(true)
        return
      }
      let rate = Double((args?["sampleRate"] as? Int) ?? 24000)
      let rawData = typedData.data
      playbackQueue.async { [weak self] in
        self?.schedulePcm(data: rawData, sampleRate: rate)
      }
      result(true)

    case "clearPlayback":
      playbackQueue.async { [weak self] in
        guard let self, let node = self.playerNode else { return }
        node.stop()
        if let engine = self.playbackEngine, engine.isRunning {
          node.play()
        }
      }
      result(true)

    case "setVolume":
      let vol = Float((args?["volume"] as? Double) ?? 1.0)
      currentVolume = max(0.0, min(1.0, vol))
      playbackQueue.async { [weak self] in
        guard let self else { return }
        self.playerNode?.volume = self.currentVolume
      }
      result(true)

    case "stopPlayback":
      stopPlayback()
      result(true)

    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func configureAudioSession() throws {
    let session = AVAudioSession.sharedInstance()
    try session.setCategory(
      .playAndRecord,
      mode: .voiceChat,
      options: [.defaultToSpeaker, .allowBluetooth]
    )
    try session.setActive(true)
  }

  private func startCapture() throws {
    stopCapture()
    try configureAudioSession()

    let engine = AVAudioEngine()
    let inputNode = engine.inputNode
    let inputFormat = inputNode.outputFormat(forBus: 0)
    guard inputFormat.sampleRate > 0, inputFormat.channelCount > 0 else {
      throw NSError(
        domain: "bnen.live",
        code: -1,
        userInfo: [NSLocalizedDescriptionKey: "Invalid microphone input format"]
      )
    }

    guard
      let targetFormat = AVAudioFormat(
        commonFormat: .pcmFormatInt16,
        sampleRate: 16000,
        channels: 1,
        interleaved: true
      ),
      let converter = AVAudioConverter(from: inputFormat, to: targetFormat)
    else {
      throw NSError(
        domain: "bnen.live",
        code: -2,
        userInfo: [NSLocalizedDescriptionKey: "Failed to initialize PCM converter"]
      )
    }

    captureConverter = converter
    captureEngine = engine

    inputNode.installTap(onBus: 0, bufferSize: 1024, format: inputFormat) { [weak self] buffer, _ in
      guard let self else { return }
      self.captureQueue.async {
        self.convertAndEmit(buffer: buffer, targetFormat: targetFormat, converter: converter)
      }
    }

    engine.prepare()
    try engine.start()
  }

  private func convertAndEmit(
    buffer: AVAudioPCMBuffer,
    targetFormat: AVAudioFormat,
    converter: AVAudioConverter
  ) {
    let ratio = targetFormat.sampleRate / buffer.format.sampleRate
    let estimatedFrames = AVAudioFrameCount(Double(buffer.frameLength) * ratio) + 64
    guard
      let outBuffer = AVAudioPCMBuffer(pcmFormat: targetFormat, frameCapacity: estimatedFrames)
    else {
      return
    }

    var provided = false
    var error: NSError?
    let status = converter.convert(to: outBuffer, error: &error) { _, outStatus in
      if provided {
        outStatus.pointee = .noDataNow
        return nil
      }
      provided = true
      outStatus.pointee = .haveData
      return buffer
    }

    guard
      error == nil,
      status != .error,
      outBuffer.frameLength > 0,
      let channelData = outBuffer.int16ChannelData
    else {
      return
    }

    let byteCount = Int(outBuffer.frameLength) * MemoryLayout<Int16>.size
    let data = Data(bytes: channelData[0], count: byteCount)
    DispatchQueue.main.async { [weak self] in
      self?.eventSink?(FlutterStandardTypedData(bytes: data))
    }
  }

  private func stopCapture() {
    guard let engine = captureEngine else { return }
    engine.inputNode.removeTap(onBus: 0)
    engine.stop()
    captureEngine = nil
    captureConverter = nil
  }

  private func ensurePlaybackEngine(sampleRate: Double) {
    if let engine = playbackEngine, engine.isRunning, currentPlaybackRate == sampleRate {
      return
    }
    releasePlaybackEngine()

    do {
      try configureAudioSession()
      guard
        let format = AVAudioFormat(
          commonFormat: .pcmFormatFloat32,
          sampleRate: sampleRate,
          channels: 1,
          interleaved: false
        )
      else {
        return
      }
      let engine = AVAudioEngine()
      let node = AVAudioPlayerNode()
      engine.attach(node)
      engine.connect(node, to: engine.mainMixerNode, format: format)
      engine.prepare()
      try engine.start()
      node.volume = currentVolume
      node.play()

      playbackEngine = engine
      playerNode = node
      playbackFormat = format
      currentPlaybackRate = sampleRate
    } catch {
      releasePlaybackEngine()
    }
  }

  private func schedulePcm(data: Data, sampleRate: Double) {
    ensurePlaybackEngine(sampleRate: sampleRate)
    guard
      let node = playerNode,
      let format = playbackFormat
    else {
      return
    }

    let sampleCount = data.count / MemoryLayout<Int16>.size
    guard sampleCount > 0 else { return }

    guard
      let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(sampleCount)),
      let floatData = buffer.floatChannelData
    else {
      return
    }
    buffer.frameLength = AVAudioFrameCount(sampleCount)

    data.withUnsafeBytes { rawPtr in
      let int16Ptr = rawPtr.bindMemory(to: Int16.self)
      let outPtr = floatData[0]
      for i in 0..<sampleCount {
        let sample = Int16(littleEndian: int16Ptr[i])
        outPtr[i] = Float(sample) / 32768.0
      }
    }

    if !node.isPlaying {
      node.play()
    }
    node.scheduleBuffer(buffer, completionHandler: nil)
  }

  private func stopPlayback() {
    playbackQueue.async { [weak self] in
      self?.releasePlaybackEngine()
    }
  }

  private func releasePlaybackEngine() {
    playerNode?.stop()
    playbackEngine?.stop()
    playerNode = nil
    playbackEngine = nil
    playbackFormat = nil
  }

  override func applicationWillTerminate(_ application: UIApplication) {
    stopCapture()
    releasePlaybackEngine()
    super.applicationWillTerminate(application)
  }
}
