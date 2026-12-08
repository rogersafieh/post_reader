# Post Reader

Flutter Lab 2 for AI-Based Mobile Apps at Kinneret Academic College. Post Reader reads posts from JSONPlaceholder and sends a sample post to the same REST API.

## Run and test

```sh
flutter doctor
flutter pub get
flutter run -d chrome
flutter analyze
flutter test
```

To run on Android, start an emulator, find its ID with `flutter devices`, and pass that ID to `flutter run -d`. The main Android manifest includes Internet permission for release builds.

If Chrome's debug service times out, run `flutter build web` and serve `build/web` with a local HTTP server. The lab's browser checks used a compiled build.

The app loads 100 posts from `GET /posts`. Pull down at the top of the list to refresh. After a failed request, use **Retry**. The send button posts the lab's sample title and body and shows **Created post #101** on success. JSONPlaceholder simulates creation, so the sample does not become part of the list.

## Ask AI challenge

The challenge uses Ollama's [chat API](https://docs.ollama.com/api/chat). `AiService.ask` sends the prompt as JSON and takes the answer from `message.content`. Local Ollama uses the `qwen2.5vl:3b` model and requires no API key.

With Ollama running locally, run these commands for the Android emulator. Replace `emulator-5556` with your device ID. Use the Android SDK's `platform-tools/adb` path if `adb` is absent from your PATH.

```sh
ollama pull qwen2.5vl:3b
adb -s emulator-5556 reverse tcp:11434 tcp:11434
flutter run -d emulator-5556
```

Open **Ask AI**, enter a question, and tap **Send**. The Android debug build permits HTTP only to `localhost` for this setup. The service also supports `AI_ENDPOINT` and `AI_MODEL` as Dart defines. Any optional `AI_API_KEY` must be supplied with a Dart define and an HTTPS endpoint. Client builds can expose embedded values, so a distributed app should keep the key on a backend.

## Evidence and submission

The `screenshots` folder contains captures of the running application. JSONPlaceholder's `/posts/1` returned one object with `userId`, `id`, `title` and `body`. `/posts` returned 100 objects, and the deliberately invalid `/postsXYZ` returned 404. The app uses `/posts`.

| Capture | Environment |
| --- | --- |
| [Loading spinner](screenshots/01-loading.png) | Android emulator |
| [Post list](screenshots/02-post-list.png) | Chrome |
| [Created post #101](screenshots/03-created-post.png) | Chrome |
| [Ask AI answer](screenshots/04-ask-ai.png) | Android emulator, local Ollama |

Chrome verified the live GET, a second GET from pull-to-refresh, the 404 error and successful Retry, and the POST with HTTP 201. The Android emulator launched the app and showed its loading and timeout states. It could not resolve JSONPlaceholder during testing, so the live public API checks ran in Chrome.

`flutter analyze` reported no issues, and all six automated tests passed. Ask AI returned a live answer from the local model through the Android app.

## Understanding the lab

1. `fetchPosts()` returns a `Future<List<Post>>` because the response arrives later, while Flutter can keep drawing and responding to input.
2. Calling `fetchPosts()` inside `build()` would start a request on every rebuild. Keeping the future in state avoids duplicate requests and flickering.
3. For `/posts`, `jsonDecode` gives a list of maps. `Post.fromJson` turns each map into a typed object with fields the Dart compiler can check.
4. `FutureBuilder` shows a spinner while waiting, a message and Retry if the request fails, and the post list when it succeeds.
5. HTTP 200 means the request succeeded. HTTP 201 means it succeeded and reports creation of a resource.
6. A key embedded in client code can be extracted from the app or Git history. Someone could use it on the owner's account, so a shipped app should keep the key on a backend.

## AI usage disclosure

I used Codex to implement the lab from the handout, write the tests and README, and run the app and collect the submission evidence. Codex also compared the model's types to the API sample, fixed the `setState` errors exposed by testing, and troubleshot the emulator and local model while verifying the app.
