module Posse
  module ProcessManagers
    module ProcessManager
      macro included
        Log = ::Log.for(self)

        @@router = nil
        @@store : Posse::Projectors::Stores::Store? = nil

        {% schema_type = @type.name.gsub(/::/, ".").stringify %}

        def self.schema_type : String
          {{ schema_type }}
        end

        macro finished
          \{% handlers = [] of ASTNode %}

          \{% for method in @type.class.methods %}
            \{% if method.name.stringify.starts_with?("_react_") %}
              \{% handlers << method %}
            \{% end %}
          \{% end %}

          def self.handle(event : Posse::Events::Event, metadata : Hash(String, JSON::Any)) : Nil
            \{% if handlers.empty? %}
              Log.debug { "No reactions registered, skipping event #{event.schema_type}" }
              return
            \{% else %}
              router = @@router || raise Posse::ProcessManagers::Exceptions::RouterNotConfigured.new(self.name)
              key = "process_manager:#{self.schema_type}"

              if store = @@store
                if raw_event_number = metadata["event_number"]?
                  event_number = raw_event_number.as_i64

                  if current_version = store.version(key)
                    if event_number <= current_version
                      Log.warn { "Skipping already-seen event #{event_number} for #{self.schema_type} (last seen: #{current_version})" }
                      return
                    end
                  end
                end
              end

              case event
              \{% for method in handlers %}
              when \{{ method.args[0].restriction }}
                Log.debug { "Reacting to #{event.schema_type}" }
                \{{ method.name }}(event, metadata, router)
              \{% end %}
              else
                Log.debug { "No matching reaction for #{event.schema_type}, skipping" }
                return
              end

              if store = @@store
                if raw_event_number = metadata["event_number"]?
                  event_number = raw_event_number.as_i64
                  multi = Posse::Projectors::Multi.new

                  multi.track_version(key, event_number)

                  begin
                    store.commit(multi)
                    Log.debug { "Tracked version #{event_number} for #{self.schema_type}" }
                  rescue exception : Posse::Projectors::Exceptions::AlreadySeenEvent
                    Log.warn { "Skipping already-processed event #{event_number} for #{self.schema_type}" }
                    return
                  end
                end
              end
            \{% end %}
          end
        end
      end

      macro react(event_type, &block)
        {%
          method_name = ("_react_" + event_type.stringify.gsub(/[^a-zA-Z0-9_]/, "_") + "_" + block.line_number.stringify).id
          event_argument = block.args[0] || "_event".id
          metadata_argument = block.args[1] || "_metadata".id
          router_argument = block.args[2] || "_router".id
        %}

        def self.{{ method_name }}(
          {{ event_argument }}  : {{ event_type }},
          {{ metadata_argument }}   : Hash(String, JSON::Any),
          {{ router_argument }}
        )
          {{ block.body }}
        end
      end

      macro router(router_class)
        @@router = {{ router_class }}
      end

      macro store(store_expression)
        {% if store_expression.is_a?(Call) %}
          @@store = {{ store_expression }}
        {% else %}
          @@store = {{ store_expression }}.new
        {% end %}
      end
    end
  end
end
