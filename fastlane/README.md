fastlane documentation
----

# Installation

Make sure you have the latest version of the Xcode command line tools installed:

```sh
xcode-select --install
```

For _fastlane_ installation instructions, see [Installing _fastlane_](https://docs.fastlane.tools/#installing-fastlane)

# Available Actions

## iOS

### ios screenshots

```sh
[bundle exec] fastlane ios screenshots
```

Generate App Store screenshots on iPhone 17 Pro Max simulator

### ios review_video

```sh
[bundle exec] fastlane ios review_video
```

Record App Review demo video on iPhone 17 Pro Max Simulator

### ios upload_review_video

```sh
[bundle exec] fastlane ios upload_review_video
```

Upload App Review attachment video and updated notes

### ios metadata

```sh
[bundle exec] fastlane ios metadata
```

Upload metadata and screenshots to App Store Connect

### ios submit_review

```sh
[bundle exec] fastlane ios submit_review
```

Submit the latest build for App Review

### ios submit

```sh
[bundle exec] fastlane ios submit
```

Generate screenshots, upload metadata, and submit for review

### ios build

```sh
[bundle exec] fastlane ios build
```

Build and archive for App Store

### ios upload

```sh
[bundle exec] fastlane ios upload
```

Upload build to App Store Connect

### ios create_app

```sh
[bundle exec] fastlane ios create_app
```

Create the App Store Connect app record

### ios release

```sh
[bundle exec] fastlane ios release
```

Build, upload binary, and push metadata

----

This README.md is auto-generated and will be re-generated every time [_fastlane_](https://fastlane.tools) is run.

More information about _fastlane_ can be found on [fastlane.tools](https://fastlane.tools).

The documentation of _fastlane_ can be found on [docs.fastlane.tools](https://docs.fastlane.tools).
