# fitfood

**An open-source, local-first nutrition and workout journal for iPhone.**

fitfood brings food intake, workout planning and exercise energy expenditure into one daily view. It starts with an empty journal: there are no personal meal plans, calorie targets, weights or workout results bundled with the app.

## Features

- Plan any meal and mark individual planned foods as eaten; log additional foods separately.
- Log calories, protein, fat and carbohydrates for whole portions; compare the day's plan with actual intake.
- Drag muscle groups or exercises onto calendar dates, reorder sessions, and record sets, weights and repetitions. The catalog contains 25 generic exercises including cardio, with no prescribed weights.
- Record cardio duration, speed, incline, heart rate and exercise calories; log strength energy separately to avoid double counting.
- Review daily and weekly totals. Net energy is intake minus the exercise energy **you enter**, not total metabolic expenditure or a weight-loss prescription.
- Optional meal/photo/menu estimates using your own ChatGPT account. No account is needed for the local diary. Availability depends on your account and supported models.

## Build and run

Requirements: macOS, Xcode with the iOS SDK, iOS 17 or newer. No third-party Swift package dependencies.

1. Clone the repository and open `fitfood.xcodeproj` in Xcode.
2. Select your iPhone or an iOS Simulator. For an iPhone, choose your own Apple development team and a unique bundle identifier in Signing & Capabilities.
3. Build and Run. This project is source code, not an App Store distribution or a signed IPA.

```sh
swift test
xcodebuild -project fitfood.xcodeproj -target fitfood -configuration Release \
  -sdk iphoneos CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO build
```

The first community release passed the Swift core tests and unsigned Xcode iPhone Release build. Device/simulator UI and live OAuth in this separate community bundle still need verification. Manual logging works without OpenAI access; the optional model currently targets GPT-6.2 Sol and fails closed if unavailable. See the [Sign in with ChatGPT documentation](https://developers.openai.com/siwc/token-sharing-open-source/sign-in) and [models and inference](https://developers.openai.com/siwc/token-sharing-open-source/models-and-inference).

## Privacy and limitations

The journal is written locally with iOS complete file protection; it is excluded from backup. Uninstalling the app deletes the journal. No cloud synchronization, analytics SDK, accounts on our own server or API keys are bundled. Optional AI requests send only the chosen meal description and selected image **after you tap Estimate** to OpenAI. The photo is resized and not stored in the journal; the response is an editable estimate, not a medical or nutrition measurement. OAuth credentials remain in the iOS Keychain. Requests opt out of response storage; OpenAI's own terms and privacy policy still apply to processing.

Do not use the project as medical advice, and do not post personal food logs, credentials, or health details in GitHub issues.

## Contributing

Issues and pull requests are welcome, especially for accessibility, internationalization, local journal export, exercise catalog improvements, and verified testing on real devices. See [CONTRIBUTING.md](CONTRIBUTING.md). This is an early community release; no claim of broad adoption or production certification is made.

## License

MIT. The original, programmatically drawn app icon is included under the same license. fitfood is not affiliated with OpenAI or Apple.
