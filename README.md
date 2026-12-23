<h1 align="center">
  <br>
  <img src="./icon.png" alt="Godot Leaderboard" width=256>
  <br>
  Godot Leaderboard
  <br>
</h1>

<h4 align="center">Godot plugin to request Leaderboard on Android/iOS. Supports Godot 3 & 4</a>.</h4>

<p align="center">
  <a href="https://github.com/kyoz/godot-leaderboard/releases">
    <img src="https://img.shields.io/github/v/tag/kyoz/godot-leaderboard?label=Version&style=flat-square">
  </a>
  <span>&nbsp</span>
  <a href="https://github.com/kyoz/godot-leaderboard/actions">
    <img src="https://img.shields.io/github/actions/workflow/status/kyoz/godot-leaderboard/release.yml?label=Build&style=flat-square&color=00ad06">
  </a>
  <span>&nbsp</span>
  <a href="https://github.com/kyoz/godot-leaderboard/releases">
    <img src="https://img.shields.io/github/downloads/kyoz/godot-leaderboard/total?style=flat-square&label=Downloads&color=de3f00">
  </a>
  <span>&nbsp</span>
  <img src="https://img.shields.io/github/stars/kyoz/godot-leaderboard?style=flat-square&color=c99e00">
  <span>&nbsp</span>
  <img src="https://img.shields.io/github/license/kyoz/godot-leaderboard?style=flat-square&color=fc7b03">
</p>

<p align="center">
  <a href="#about">About</a> •
  <a href="#installation">Installation</a> •
  <a href="#usage">Usage</a> •
  <a href="#api">API</a> •
  <a href="#notes">Notes</a> •
  <a href="#contribute">Contribute</a> •
  <a href="https://github.com/kyoz/godot-leaderboard/releases">Downloads</a> 
</p>

<p align="center">
  <img src="./demo.jpg" style="max-width: 580px; border-radius: 24px">
</p>

# About

This plugin helps you to easy implement simple Leaderboard on your mobile game (Android/iOS).

Built using automation scripts combined with CI/CD to help speed up the release progress as well as the release of hotfixes which save some of our time.

Supports Godot 3 & 4.

# Installation

Download the plugin from [Releases](https://github.com/kyoz/godot-leaderboard/releases). Choose the files that match your Godot version:

- `android-template-<godot version>.zip` for Android
- `ios-template-<godot version>.zip` for iOS

Then follow the guide for your version: [Godot 4.2+](#godot-42) or [Godot 3.x, 4.0, 4.1](#godot-3x-40-41).

## Setup your leaderboard

- **Android**: follow this [instruction](https://developer.android.com/games/pgs/console/setup) to setup Play Games Services, then [create your leaderboard](https://developer.android.com/games/pgs/leaderboards) on Play Console.
- **iOS**: create your leaderboard on App Store Connect (this is really easy).

## Godot 4.2+

### Android

1. Extract the Android zip to the root folder of your project (where `project.godot` is).
2. Open `Project > Project Settings > Plugins` and enable `Leaderboard`.
3. Open `Project > Install Android Build Template...` and install it, if you haven't yet.
4. Open `Project > Export...`, select your Android preset and enable `Use Gradle Build`.
5. Add your [Play Games Services project ID](#play-games-services-project-id-android).

The Google Play libraries are added automatically.

> **Upgrading from an old version?** Remove `Leaderboard.gdap` and `leaderboard-release.aar` from `android/plugins` first, or the build can fail because of duplicate classes. Also update the autoload file, it has some important fixes.

### iOS

1. Extract the iOS zip to `ios/plugins` in your project.
2. Open `Project > Export...`, select your iOS preset and enable `Leaderboard` in the `Plugins` section.
3. Enable Game Center: tick `Entitlements > Game Center` in the export preset if your Godot version has it, or add the `Game Center` capability in your Xcode project.

### Autoload

1. Download [Leaderboard.gd](./autoload/godot_4/Leaderboard.gd) and put it in your project, for example `autoload/Leaderboard.gd`.
2. Open `Project > Project Settings > Globals > Autoload` (or the `Autoload` tab on older versions) and add it with the name `Leaderboard`.

Your project should look like this:

```
your_project/
├── addons/
│   └── leaderboard/
│       ├── leaderboard-release.aar
│       ├── leaderboard_export_plugin.gd
│       └── plugin.cfg
├── autoload/
│   └── Leaderboard.gd
├── ios/
│   └── plugins/
│       └── leaderboard/
│           ├── leaderboard.debug.a
│           ├── leaderboard.gdip
│           └── leaderboard.release.a
└── project.godot
```

Now go to [Usage](#usage).

## Godot 3.x, 4.0, 4.1

### Android

1. Install the Android build template, and enable the [custom/Gradle build](https://docs.godotengine.org/en/stable/tutorials/export/android_gradle_build.html) in your Android export preset.
2. Extract the Android zip to `android/plugins` in your project.
3. In your Android export preset, enable the `Leaderboard` plugin.
4. Add your [Play Games Services project ID](#play-games-services-project-id-android).

### iOS

1. Extract the iOS zip to `ios/plugins` in your project.
2. Enable the `Leaderboard` plugin in your iOS export preset.
3. Add the `Game Center` capability in your Xcode project.

### Autoload

Download the autoload file for [Godot 3](./autoload/godot_3/Leaderboard.gd) or [Godot 4](./autoload/godot_4/Leaderboard.gd), then add it to your project's Autoload list with the name `Leaderboard`.

## Play Games Services project ID (Android)

You can find the project ID on Play Console, `Grow users > Play Games Services > Setup and management > Configuration`. Without it, the leaderboard will not work on Android (you will get `ERROR_INIT`).

1. Create `android/build/res/values/games_ids.xml`:

```xml
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <string name="game_services_project_id" translatable="false">YOUR_PROJECT_ID</string>
</resources>
```

2. Add this inside the `<application>` tag of `android/build/src/main/AndroidManifest.xml` (older Godot versions: `android/build/AndroidManifest.xml`):

```xml
<meta-data
    android:name="com.google.android.gms.games.APP_ID"
    android:value="@string/game_services_project_id" />
```

Do this again whenever you reinstall the Android build template.

# Usage

An `autoload` script is provided for easier use of this plugin.

Download [autoload file](./autoload) (match your Godot version). Add it to your project `autoload` list.

Then you can easily use the plugin anywhere with:

```gdscript
Leaderboard.init()
Leaderboard.signIn()
Leaderboard.fetchHighScore(leaderboard_id)
Leaderboard.submitHighScore(leaderboard_id, highscore)
...

# Godot 3
Leaderboard.connect("on_authenticated", self, "_on_authenticated")
Leaderboard.connect("on_leaderboard_event", self, "_on_leaderboard_event")

# Godot 4
Leaderboard.on_authenticated.connect(_on_authenticated)
Leaderboard.on_leaderboard_event.connect(_on_leaderboard_event)
```

"Why do I have to call `init()`?"  

Well, if you don't want to, you can change `init()` to `_ready()` on the `autoload` file. But in my experience, when using a lot of plugins, initializing all plugins on `_ready()` is not a good idea. This way, you can choose whenever to initialize the plugin e.g. when showing a loading scene, etc.

For more detail, see [examples](./example/)

# API

## Methods

```gdscript
bool check_authenticated() # Return the last known status, the newest one comes with `on_authenticated`

void signIn() # Sign in (Shoud use `check_authenticated` to check before signIn)

void fetchHighScore(leaderboard_id: String) # Fetch user highscore (must signed in)

void submitHighScore(leaderboard_id: String, score: int) # Submit user highscore (must signed in)

void show(leaderboard_id: String) # Show leaderboard
```

## Signals

```gdscript
signal on_authenticated(is_authenticated: bool) # Return authenticated status
signal on_leaderboard_error(error_code: String) # Throw error, view error codes
signal on_leaderboard_event(event_code: String) # Throw event, check event codes
signal on_high_score_fetched(highscore: int) # Return highscore, in case player remove and reinstall the game, we should update ingame's highscore to match leaderboard's highscore
```

## Error Codes

> `ERROR_INIT`

Android only. Can't init Play Games Services, check your [project ID](#play-games-services-project-id-android)

> `ERROR_INIT_NO_ROOT`

iOS only. Can't show the sign in screen because the game doesn't have a window yet

> `PLAYER_NO_SCORE`

The player doesn't have any score on this leaderboard yet

> `ERROR_FETCH_HIGHSCORE_FAILED`

Fetch highscore error, either your leaderboard_id is wrong or your leaderboard setup is not correct

> `ERROR_CANT_SHOW_LEADERBOARD`

Show leaderboard failed, you should check for your leaderboard, credentials (Android) setup. The player must sign in first


## Event Codes

> `EVENT_SUBMIT_SCORE_OK`

Submit highscore success, yeah


> `EVENT_SUBMIT_SCORE_ERROR`

Submit highscore failed, check your `leaderboard_id` and your leaderboard, credentials setup

# Notes

Testing on iOS is pretty simple.  

However, when testing on Android, you have to publish your app to Google Play Console, or at least make it public to [Internal Testing](https://play.google.com/console/about/internal-testing/) or else the leaderboard Popup will not show.

# Contribute

I want to contribute to the Godot community so I create these plugins. I've prepared almost everything to help simplify and speed up the development and release progress.

With only one command, you can build and release this plugin. Read [DEVELOP.md](./DEVELOP.md) for more information.

If you find bugs, please open issues.

If you have time to fix bugs or improve the plugins, please open PR. It's always welcomed and appreciated.

# License

MIT © [Kyoz](mailto:banminkyoz@gmail.com)