require "./store"

module Posse
  module Projectors
    module Stores
      class InMemory
        Log = ::Log.for(self)

        include Posse::Projectors::Stores::Store

        getter records = Hash(String, JSON::Any).new
        getter versions = Hash(String, Int64).new

        def initialize
          @mutex = Mutex.new(protection: :reentrant)
        end

        def commit(multi : Posse::Projectors::Multi) : Nil
          @mutex.synchronize do
            if version_track = multi.version_track
              current_last_seen = @versions[version_track.projection_name]? || 0_i64

              if version_track.last_seen_event_number <= current_last_seen
                Log.warn { "Skipping already-seen event #{version_track.last_seen_event_number} for #{version_track.projection_name} (last seen: #{current_last_seen})" }

                raise Posse::Projectors::Exceptions::AlreadySeenEvent.new(
                  version_track.projection_name,
                  version_track.last_seen_event_number
                )
              end

              Log.debug { "Tracking version #{version_track.last_seen_event_number} for #{version_track.projection_name}" }
              @versions[version_track.projection_name] = version_track.last_seen_event_number
            end

            Log.debug { "Executing #{multi.operations.size} operation(s)" }
            multi.operations.each(&.call(self))

            Log.debug { "Executing #{multi.mutations.size} mutation(s)" }
            multi.mutations.each(&.call(self))
          end

          Log.debug { "Executing #{multi.actions.size} action(s)" }
          multi.actions.each(&.call(self))
        end

        def transaction(&block : Posse::Projectors::Stores::Store -> Nil) : Nil
          raise Posse::Projectors::Exceptions::TransactionNotSupported.new("InMemory store does not support transactions")
        end

        def version(projection_name : String) : Int64?
          @mutex.synchronize do
            @versions[projection_name]?
          end
        end

        def fetch(key : String, type : T.class) : T? forall T
          @mutex.synchronize do
            if payload = @records[key]?
              T.from_json(payload.to_json)
            end
          end
        end

        def exists?(key : String) : Bool
          @mutex.synchronize do
            @records.has_key?(key)
          end
        end

        def insert(key : String, value : JSON::Any) : Nil
          @mutex.synchronize do
            if @records.has_key?(key)
              Log.warn { "Key #{key} already exists, skipping insert" }
              return
            end

            @records[key] = value
          end
        end

        def upsert(key : String, value : JSON::Any) : Nil
          @mutex.synchronize do
            @records[key] = value
          end
        end

        def delete(key : String) : Nil
          @mutex.synchronize do
            @records.delete(key)
          end
        end
      end
    end
  end
end
