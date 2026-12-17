# 20 - Request State

Request state is per-request storage. Middleware can write values into it, and later middleware or the route can read those values from the same request. Values stored in request state do not carry over to the next request.

Request state follows the same key pattern as environment values. You can use the `@Entry` macro here, too:

    extension RequestStateValues {
        @Entry var currentUser: User?
        @Entry var trace: [String] = []
    }

The default for `currentUser` is `nil`. Each request starts with an empty `trace`.

There's one difference between using `@Entry` here and using it in the environment. If you haven't set a value yet, Meridian runs the initializer the first time you read the property and stores the result for that request. So, for example, `@Entry var cache = Cache()` gives each request that reads `cache` its own cache.

If you'd like to set up `currentUser` by hand instead, first define a key:

    struct CurrentUserKey: RequestStateKey {
        static var defaultValue: User? {
            nil
        }
    }

The value for a request state key must be `Sendable`, so custom types stored in request state should conform to `Sendable`.

Then add a typed property to `RequestStateValues`:

    extension RequestStateValues {
        var currentUser: User? {
            get {
                self[CurrentUserKey.self]
            }
            set {
                self[CurrentUserKey.self] = newValue
            }
        }
    }

Now middleware can write the value:

    struct AuthMiddleware: Middleware {

        @Header("X-Auth-Token") var authToken

        @EnvironmentObject var database: Database

        @RequestState(\.currentUser) var currentUser

        func execute(next: Responder) async throws -> Response {
            currentUser = database.user(for: authToken)
            return try await next.execute()
        }
    }

And a route can read it:

    struct ProfileRoute: Responder {

        @RequestState(\.currentUser) var currentUser

        func execute() throws -> Response {
            guard let currentUser else {
                throw MissingAuth()
            }
            return JSON(currentUser)
        }
    }

You can also use request state from later middleware. Because `@RequestState` reads and writes live request storage, it observes changes made by earlier middleware during the same request.

This works in a response, too. For example, a response can read changes that middleware makes after `next.execute()` returns.
