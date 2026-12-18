# 19 - Deploying to Heroku

Deploying Meridian apps to Heroku is very similar to other Swift on the server frameworks. You need 3 things.

1. Set your app's buildpack to [https://github.com/vapor-community/heroku-buildpack/](https://github.com/vapor-community/heroku-buildpack/). This can be done in your app's settings or via the Heroku CLI.
2. Create a root level file called `Procfile` with the contents:

        web: App --host 0.0.0.0 --port $PORT
    
    If your application is called something other than `App`, use that name. 
3. Ensure your database URL is being accessed by the environment variable named `DATABASE_URL`. You can access this in Swift like so:

        ProcessInfo.processInfo.environment["DATABASE_URL"]

## Prebuilt SwiftSyntax

Because Meridian relies on macros, it uses SwiftSyntax, which can sometimes cause out-of-memory crashes when compiling constrained environments. If your build fails with `compile command failed due to signal 9`, this may be the issue you're facing.

Swift Package Manager can [download a prebuilt copy of SwiftSyntax](https://forums.swift.org/t/preview-swift-syntax-prebuilts-for-macros/80202) instead. It needs a match for your Swift version, your SwiftSyntax version, and the operating system and CPU architecture of the machine doing the build.

For example, if you are building on Ubuntu 24.04 build container on x86_64, Swift 6.3.2 and SwiftSyntax 603.0.2, you can use a precompiled binary. You can lock SwiftSyntax to `6.3.2` by running this from the root of your app:

    swift package resolve swift-syntax --version 603.0.2

Commit both `.swift-version` and `Package.resolved` and deploy again. During the build, look for a line like this:

    Downloading package prebuilt https://download.swift.org/prebuilts/swift-syntax/603.0.2/swift-6.3.2-RELEASE-ubuntu_noble_x86_64-MacroSupport.tar.gz

If there's no matching binary, Swift Package Manager will build SwiftSyntax from source.
