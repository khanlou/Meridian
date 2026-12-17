# 08 - Environment

If you are familiar with SwiftUI's environment, you'll feel right at home with Meridian's. 

There are two ways to store values into Meridian's environment.

### Environment Objects

First, you can store objects (reference types) by their type. 

For example, if you have a database:

    final class Database: Sendable {
        // interesting data in here
    }

You can add this to your `Server`.

    Server(errorRenderer: BasicErrorRenderer())
        .routes({
            LogInRoute()
                .on(.get("/login"))
        })
        .environmentObject(Database())
        .listen()

You can chain as many `.environmentObject` modifiers as you need. Objects using this approach are keyed off of their type, so there can only ever be one of each type in the environment.

To get access to this database, you can use the `@EnvironmentObject` property wrapper.

    @EnvironmentObject var database: Database

`@EnvironmentObject` uses the type of the variable to find the instance of the object.

#### Dependent Environment Objects

Some environment objects are dependent on other environment objects. To construct one of those objects, you can use a special version of the `.environmentObject` modifier. For example, if your Database is dependent on the server's `loopGroup`, you can initialize that like so:

    .environmentObject(with: { env in
        Database(loopGroup: env.loopGroup)
    })

Once your database is initialized, you can use it from your responders in the same way:

    @EnvironmentObject var database: Database


### Keyed Environment Values

If the object you'd like to store in the environment is a value type, or you need multiple instances for a given type (like DateFormatters, for instance), you can set up keys. This works very similarly to SwiftUI.

For example, if you'd like to have a date formatter handy for displaying short dates, you can set one up with the `@Entry` macro like so:

    extension EnvironmentValues {
        @Entry var shortDateFormatter: DateFormatter = {
            let f = DateFormatter()
            f.timeStyle = .none
            f.dateStyle = .short
            return f
        }()

        @Entry var pageSize = 25
    }

Each of these properties gets its own key. The value for each key must conform to `Sendable`.

If you're curious what `@Entry` does for you, here's how you'd set up the same date formatter by hand. First, define a key:

    struct ShortDateFormatterKey: EnvironmentKey {
        static let defaultValue: DateFormatter = {
            let f = DateFormatter()
            f.timeStyle = .none
            f.dateStyle = .short
            return f
        }()
    }

The immediately-executed closure lets you configure the formatter before you return it. Because `defaultValue` is a stored static property, Swift runs the closure only once, the first time you access `defaultValue`.

All requests share the same default formatter. To create a separate value for each request, use [request state](20%20-%20Request%20State.md).

Then add a property to `EnvironmentValues` that uses your key:

    extension EnvironmentValues {
        var shortDateFormatter: DateFormatter {
            get {
                self[ShortDateFormatterKey.self]
            }
            set {
                self[ShortDateFormatterKey.self] = newValue
            }
        }
    }

This can be used with the `@Environment` property wrapper:

    @Environment(\.shortDateFormatter) var shortDateFormatter
    @Environment(\.pageSize) var pageSize

If you'd like to use a different page size, you can set it on your `Server` with the `.environment` modifier:

    .environment(\.pageSize, 50)

