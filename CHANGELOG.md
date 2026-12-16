## 2.0.4

- Fixed copied cURL commands being rejected by the server: the JSON body was pretty-printed but the request's original `Content-Length` was copied with it, so the server read a cut-off body (typically a `400 Invalid JSON` response). `Content-Length` and `Host` are no longer copied, and curl computes them
- cURL export copies non-JSON bodies exactly as sent; form-urlencoded and plain-text bodies were previously replaced by an `Error: FormatException` message. Bodies are passed with `--data-raw`, so a leading `@` is no longer read as a file name
- Fixed cURL export crashing for multipart requests. Fields become `--form-string` arguments and each file a `-F 'field=@filename'` placeholder to point at a local file; curl writes its own multipart boundary
- Single quotes in headers and bodies are escaped, so they no longer break the copied cURL command
- Without `Thunder(color:)`, the side handle uses the panel's surface colour and matches the toolbar buttons
- The example app's "Run test requests" button sends sample requests through a reference HTTP client, `example/lib/api_client.dart`: every method, error statuses, a slow response, large and non-JSON bodies, a multipart upload and a network failure

## 2.0.3

- Fixed mismatched toolbar colours in light-mode apps: the search and delete buttons and the handle's chevron picked up the host app's light theme, while the filter button used the panel's dark one. All toolbar buttons and the chevron now use the panel's dark theme whatever the app's theme

## 2.0.2

- Smaller README screenshots so they fit four per row on pub.dev

## 2.0.1

- Fixed README screenshots not showing on pub.dev and the example link pointing to an outdated branch

## 2.0.0

- **Breaking:** migrated from `package:flutter/material.dart` and `package:flutter/cupertino.dart` to [`material_ui`](https://pub.dev/packages/material_ui) and [`cupertino_ui`](https://pub.dev/packages/cupertino_ui). Material and Cupertino were decoupled from the Flutter SDK; the in-SDK copy is frozen and scheduled for removal ([flutter/flutter#184093](https://github.com/flutter/flutter/issues/184093), [flutter/flutter#172942](https://github.com/flutter/flutter/issues/172942))
- **Breaking:** requires Flutter >= 3.47.0 and Dart >= 3.13.0. Apps on older Flutter releases should stay on 1.1.0-dev.9
- The panel provides its own Material and Cupertino localizations, so it also works inside apps that still use `package:flutter/material.dart`
- Screenshots updated; README gains a requirements section and `fontFamily` in the configuration example

## 1.1.0-dev.9

- Response tab: large JSON bodies scroll smoothly on iOS — the body is rendered line by line, so only visible lines are laid out and painted (previously one giant `SelectableText` redrew the whole body every frame and scrolling froze); selection is now per line, the copy button still copies the full body
- `CopyableText` no longer scrolls itself: drags, mouse wheel and trackpad go to the parent list, and multi-line text no longer draws its own scrollbar
- All panel text styles derive from `Theme.of(context).textTheme` (`titleMedium` / `bodyMedium` / `bodySmall` + `copyWith`), so `Thunder(fontFamily: ...)` applies everywhere — including the HTTP and Socket detail screen titles, which previously fell back to the Cupertino system font
- Default `CopyableText` size reduced from 12.5 to 11
- Regression test for lazy, scrollable large response bodies

## 1.1.0-dev.8

- `Thunder(fontFamily: ...)` sets the panel font (default `'FreeMono'`, previously hard-coded `'Monospace'`); the family must be declared in the host app's `pubspec.yaml`, otherwise the platform default font is used
- Panel title now derives from the theme's `titleLarge` style, so it follows the configured font family
- `http` dependency relaxed from the exact pin `1.6.0` to `^1.6.0`, so apps can resolve it alongside newer `http` 1.x releases

## 1.1.0-dev.7

- Fixed `unused_catch_stack` warning flagged by the pub.dev analyzer (`catch (error, _)` → `catch (error)`)
- Added the missing library doc comment for `package:thunder/thunder.dart`

## 1.1.0-dev.6

- Interceptors can now be turned off: a disabled interceptor is a pure pass-through — traffic flows unchanged and nothing is collected or shown in the panel
  - `Thunder.middlewareEnabled` pauses/resumes HTTP recording at runtime
  - `Thunder.socketClient(enabled: false)` / `Thunder.webSocketInterceptor(enabled: false)` create silenced socket interceptors; `ThunderWebSocketInterceptor.enabled` is mutable for runtime toggling
- The shared HTTP middleware is now app-lifetime: it is no longer reset when the overlay unmounts, so the captured tear-off and the toggle always address the same instance

## 1.1.0-dev.5

- Socket session detail screen: a scroll-to-bottom button now appears when the timeline is scrolled away from the newest event

## 1.1.0-dev.4

- HTTP search fixed: logs that arrived or completed while a search was active were silently lost or leaked into the filtered view; search now filters a live view of the canonical list (same pattern as the Socket tab)
- Middleware now captures every exception, not just `ApiClientException` — a throwing handler no longer leaves the row spinning forever
- `sendBytes` fixed: it measured the stringified byte list (~4-5x inflated) instead of the request body bytes
- Copying a still-loading log or a log with a non-`ApiClientException` error no longer crashes; duplicate `Status:` line removed
- Secure lock icon now renders for `https` requests (the check could never match before)
- Sorting is deterministic: `null` fields sort last instead of comparing against `DateTime.now()`/`Duration.zero`
- Rebuild scope narrowed: a log event now rebuilds only its own tab's list instead of the whole logs screen (navbar, TabBar and both tabs)
- `RepaintBoundary` added around the host app and the sliding panel, so opening/dragging the overlay no longer repaints the application
- `LogButton` converted to a `StatelessWidget`; theme colors and status code resolved once per row build; `MediaQuery.sizeOf` used instead of full `MediaQuery` subscriptions
- Memory capped: at most 1000 HTTP logs, socket sessions and per-session timeline events are retained (oldest dropped); previously everything grew unbounded
- `SocketClient` applies a 30-second default dial timeout when `connectTimeout` is null — a never-settling dial no longer wedges the reconnect loop or makes `close()` hang forever
- JSON pretty-printing works on web: `compute` replaces `Isolate.spawn` (which threw `UnsupportedError` in browsers)
- Detail screens no longer require a `Material` ancestor (root `InkWell` replaced with `GestureDetector`)
- HTTP core test coverage added (middleware, search, sort, copy); README and pubspec description updated from the removed Dio API to the actual `package:http` middleware setup

## 1.1.0-dev.3

- Overlay screen backgrounds now blend with `Color.lerp` for a smoother, less flat panel look
- `CopyableText` rendering refined with tighter line-height and letter-spacing

## 1.1.0-dev.2

- Fixed a "setState()/markNeedsBuild() called during build" crash that occurred when a network request or WebSocket connection was started from a widget's `initState`/build; log notifications emitted during the build phase are now deferred to the end of the frame

## 1.1.0-dev.1

- WebSocket support added
- `SocketClient` added — a reconnecting WebSocket client built on `web_socket_channel ^3.0.3` (`connect`/`send`/`close`, broadcast `messages` and `states` streams, indefinite auto-reconnect, `reconnectInterval`/`connectTimeout`/`pingInterval`/`protocols`/`headers`)
- `Thunder.socketClient` and `Thunder.webSocketInterceptor` added to the public API, along with the `SocketState` sealed hierarchy and the `ThunderWebSocketLog` event model
- Socket tab added to the overlay with per-connection session rows and a live timeline detail screen (sent/received frames, state and error events, long-press to copy, transcript copy)
- Toolbar made tab-aware: search and clear act on the visible section; sorting stays HTTP-only
- HTTP logs no longer duplicate rows (loading and completed entries now share one row)
- `ThunderLogNotifier` added as a standalone `ChangeNotifier` for network logs
- `curl_extension.dart` and `middleware_extensions.dart` exported from the public API
- `ThunderColors` theming utility added for light/dark color support
- Thunder overlay UI is now fully dark regardless of the host app theme: dark scaffolds, toolbar, handle, HTTP method card tints, buttons, snackbar and JSON viewer, with the panel theme no longer inheriting the host app's text colors
- `web_socket_channel` and `logbook` added as dependencies

## 1.0.2-dev.7

- Pub score fixed

## 1.0.2-dev.6

- Pub score fixed

## 1.0.2-dev.5

- Meta package removed

## 1.0.2-dev.4

- Curl command generation improved in the log button

## 1.0.2-dev.3

- code formatted

## 1.0.2-dev.2

- Fix the issue of the pub score

## 1.0.2-dev.1

- Thunder logic changed from dio to http client

## 0.2.3

- Duplicate logs bug fixed

## 0.2.2

- Adding interceptor using Thunder.addDio(dio) method not showing logs bug fixed

## 0.2.1

- Added CopyableText widget to fix system context menu error in console logs

## 0.2.0

- Thunder.addDio(dio) method added
- Thunder.getDiosHash method added
- Thunder.getInterceptor method deprecated use Thunder.addDio(dio) instead

## 0.1.1

- Fix the issue of the pub score

## 0.1.0

- Dart version 3.8.0

## 0.0.9

- Fix the issue of the accessing Thunder.getInterceptor before the widget is created
- Icon color changed to black
- Packages version replaced with any

## 0.0.8

- Copy log data to clipboard bug fix

## 0.0.7

- Streamlined interceptor access; Screenshots changed

## 0.0.6

- Enable curly braces in flow control structures

## 0.0.5

- Fix the issue of the pub score

## 0.0.4

- Update image dimensions in the README.md

## 0.0.3

- Fix the issue of the pub score

## 0.0.2

- Pub score fixed
