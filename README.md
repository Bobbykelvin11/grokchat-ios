# Grok Chat for iOS

A Grok-style AI chat app for iPhone: dark chat UI, streaming answers, markdown,
image generation ("Imagine"), chat history — and no server of its own. You paste
your own OpenAI-compatible API key (xAI Grok, Groq, OpenRouter or OpenAI) and the
app talks to that provider directly.

Built as a SwiftUI shell around a self-contained web UI, so it compiles with
plain `xcodegen` + `xcodebuild` and no CocoaPods.

## Layout

```
project.yml                  XcodeGen spec (app target, iOS 16+)
GrokChat/
  Info.plist
  GrokChatApp.swift          SwiftUI entry point + WKWebView host
  ApiBridge.swift            Native URLSession bridge (streams responses to JS, avoids CORS)
  index.html                 The whole chat UI
  Assets.xcassets/           App icon + accent colour
```

## Build (unsigned)

```sh
brew install xcodegen
xcodegen generate
xcodebuild -project GrokChat.xcodeproj -scheme GrokChat \
  -configuration Release -sdk iphoneos -destination 'generic/platform=iOS' \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO build
```

Or run the `build-ipa` workflow in `Bobbykelvin11/ipa-factory` with:

- repo_url: this repository
- project_type: `xcodegen`

It produces an unsigned `.ipa` and publishes it as a release asset.

## Using it

1. Open the app → Settings.
2. Pick a provider and paste an API key (`console.x.ai`, `console.groq.com/keys`,
   `openrouter.ai/keys`, `platform.openai.com/api-keys`).
3. Pick a model. `grok-4` for xAI, `llama-3.3-70b-versatile` for Groq's free tier.
4. Chat. Tap 🖼 for image generation.

Keys are stored in the app's local storage on the phone only; nothing is sent
anywhere except to the API endpoint you choose.
