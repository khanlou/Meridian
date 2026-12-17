# 08 - Environment

If you are familiar with SwiftUI's environment, you'll feel right at home with Meridian's. 

There are two ways to store values into Meridian's environment.

### Environment Objects

First, you can store objects (reference types) by their type. 

For example, if you have a database:

    final class Database {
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

Use `@Entry` in an extension of `EnvironmentValues` to give each property its own key. Two properties can have the same type.

    extension EnvironmentValues {
        @Entry var pageSize = 25
        @Entry var shortDateFormatter: DateFormatter = {
            let f = DateFormatter()
            f.timeStyle = .none
            f.dateStyle = .short
            return f
        }()
    }

`@Entry` generates an `EnvironmentKey` and the property accessors. You can also define these yourself. The value must conform to `Sendable`.

All requests share the same default formatter. To create a separate value for each request, use [request state](20%20-%20Request%20State.md).

To change a default for all requests, use `.environment` on the server:

    .environment(\.pageSize, 50)

Read the values with `@Environment`:

    @Environment(\.pageSize) var pageSize
    @Environment(\.shortDateFormatter) var shortDateFormatter

