module Example
  module Projectors
    class User
      include Posse::Projectors::Projector

      store Posse::Projectors::Stores::InMemory

      project Events::UserRegistered do |event, _metadata, multi|
        projection = Projections::User.new(
          id: event.id,
          first_name: event.first_name,
          last_name: event.last_name,
          email: event.email,
          password: event.password
        )

        # Operations execute KV-specific primitives (insert, upsert, delete).
        # Regardless of storage backend (InMemory, Postgres, etc.), operations target
        # dedicated Key-Value spaces managed by the projection version store.
        multi.operation do |store|
          store.insert("user:#{event.id}", JSON.parse(projection.to_json))
        end

        # Mutations provide direct access to backend-native capabilities (e.g., executing
        # relational SQL or raw transactions) within the unit-of-work commit boundary.
        multi.mutation do |store|
          Log.info { "User registered through mutation: #{event.id}" }
        end

        # Actions execute after state mutations are committed. Use actions for side-effects,
        # external notifications, or custom logic tied to the commit lifecycle.
        multi.action do |store|
          Log.info { "User registered through action: #{event.id}" }
        end
      end

      project Events::UserFirstNameChanged do |event, _metadata, multi|
        multi.operation do |store|
          if current = store.fetch("user:#{event.id}", Projections::User)
            current.first_name = event.first_name

            store.upsert("user:#{event.id}", JSON.parse(current.to_json))
          end
        end
      end

      project Events::WelcomeSent do |_event, _metadata, multi|
        multi
      end
    end
  end
end
