# BN→EN Live — iPhone (iOS) Build ও ইনস্টল গাইড

> Developed By Mamun Golder

Windows পিসি থেকে সরাসরি `.ipa` বিল্ড করা যায় না (macOS + Xcode লাগে)। তাই এই প্রজেক্টে **iOS নেটিভ সাপোর্ট** এবং **Cloud Mac Build** (GitHub Actions ও Codemagic) কনফিগারেশন তৈরি করে দেওয়া হয়েছে।

---

## কী কী যুক্ত করা হয়েছে
- **`ios/Runner/Info.plist`** — অ্যাপের নাম `BN→EN Live`, `Microphone` ও `Speech Recognition` অনুমতি।
- **`ios/Runner/AppDelegate.swift`** — `AVAudioEngine` + `AVAudioPlayerNode` দিয়ে নেটিভ iOS রিয়েল-টাইম অডিও ক্যাপচার (16 kHz PCM16, Echo Cancellation-সহ) ও প্লেব্যাক (24 kHz PCM16)।
- **`.github/workflows/ios-build.yml`** — GitHub Actions (`macos-latest`) দিয়ে ফ্রি unsigned `.ipa` বিল্ড।
- **`codemagic.yaml`** — Codemagic (`mac_mini_m2`) দিয়ে unsigned `.ipa` বিল্ড।

---

## পদ্ধতি ১: GitHub Actions দিয়ে `.ipa` তৈরি (সবচেয়ে সহজ)

1. GitHub-এ একটি নতুন রিপোজিটরি তৈরি করুন (যেমন: `bn-en-live-interpreter`)।
2. এই ফোল্ডারে (`C:\FlutterApps\english_conversion_app`) টার্মিনাল খুলে কোড পুশ করুন:
   ```cmd
   git init
   git add .
   git commit -m "Add Flutter BN-EN Live interpreter with iOS cloud build"
   git branch -M main
   git remote add origin https://github.com/YOUR_USERNAME/bn-en-live-interpreter.git
   git push -u origin main
   ```
3. GitHub-এ রিপোজিটরির **Actions** ট্যাবে যান → **`Build iOS App (Unsigned IPA)`** workflow চলবে (প্রায় ১০–১৫ মিনিট লাগবে)।
4. বিল্ড শেষ হলে **Artifacts** অংশ থেকে **`BN_EN_Live_iOS_unsigned_ipa`** জিপ ফাইলটি ডাউনলোড ও আনজিপ করলে **`BN_EN_Live_iOS_unsigned.ipa`** পাবেন।

---

## পদ্ধতি ২: Codemagic দিয়ে `.ipa` তৈরি

1. [codemagic.yaml](codemagic.yaml)-সহ প্রজেক্টটি GitHub-এ পুশ করুন।
2. [Codemagic](https://codemagic.io)-এ লগইন করে ওই GitHub রিপোজিটরিটি যুক্ত করুন।
3. **`BN→EN Live iOS Unsigned IPA`** workflow সিলেক্ট করে **Start new build** চাপুন।
4. বিল্ড শেষ হলে **`BN_EN_Live_iOS_unsigned.ipa`** ডাউনলোড করুন।

---

## ডাউনলোড করা `.ipa` ফাইলটি iPhone-এ ইনস্টল করার উপায়

### বিকল্প A: ফ্রি Apple ID দিয়ে (**Sideloadly** — Windows থেকেই!)
1. Windows-এ [Sideloadly](https://sideloadly.io/) (এবং iTunes/Apple Devices) ইনস্টল করুন।
2. iPhone-টি USB কেবল দিয়ে পিসিতে লাগান ও ফোনে **Trust** দিন।
3. Sideloadly-তে **`BN_EN_Live_iOS_unsigned.ipa`** ফাইলটি ড্র্যাগ করে দিন।
4. আপনার সাধারণ (ফ্রি) Apple ID দিয়ে **Start** চাপুন।
5. ইনস্টল হলে iPhone-এ **Settings → General → VPN & Device Management** → আপনার Apple ID-তে **Trust** দিন।  
   *(ফ্রি Apple ID-তে প্রতি ৭ দিন পর পর refresh করতে হয়; পেইড Apple Developer Account থাকলে ১ বছর / App Store / TestFlight ব্যবহার করা যায়।)*

### বিকল্প B: Mac ও Xcode থাকলে
Mac-এ প্রজেক্ট কপি করে চালান:
```bash
flutter pub get
open ios/Runner.xcworkspace
```
Xcode-এ **Signing & Capabilities** → নিজের Apple Team সিলেক্ট করে কেবল দিয়ে লাগানো iPhone-এ **Run** চাপুন।

---

## টিপস
- iOS-এ বাংলার `Speech Recognition` সব ফোনে একই রকম নাও হতে পারে; **Gemini Live Translate** মোড (Settings-এ API Key দিয়ে) এবং **ম্যানুয়াল বাংলা টাইপ** সব iPhone-এ চমৎকার কাজ করে।
- একই প্রজেক্ট থেকে Android APK তৈরি করতে চাইলে: `flutter build apk --release`।
