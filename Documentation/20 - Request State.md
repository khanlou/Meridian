# 20 - Request State

Request state is per-request storage. Middleware can write values into it, and later middleware or the route can read those values from the same request. Values stored in request state do not carry over to the next request.

Use `@Entry` in an extension of `RequestStateValues`:

    extension RequestStateValues {
        @Entry var currentUser: User?
        @Entry var trace: [String] = []
    }

`@Entry` generates a `RequestStateKey` and the property accessors. You can also define these yourself. The value must conform to `Sendable`.

The default for `currentUser` is `nil`. Each request starts with an empty `trace`. If no one has set the value, Meridian runs the initializer on the first read and stores the result for that request. For example, `@Entry var cache = Cache()` creates a separate cache for each request that reads it.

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

Middleware, the route, and the response all read the same request state. For example, a response can read changes that middleware makes after `next.execute()` returns.
