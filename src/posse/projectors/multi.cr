module Posse
  module Projectors
    class Multi
      Log = ::Log.for(self)

      alias Operation = Proc(Stores::Store, Nil)
      alias Mutation = Proc(Stores::Store, Nil)
      alias Action = Proc(Stores::Store, Nil)

      getter operations = [] of Operation
      getter mutations = [] of Mutation
      getter actions = [] of Action

      property version_track : VersionTrack? = nil

      def operation(&block : Stores::Store -> Nil)
        @operations << Operation.new(&block)
        self
      end

      def mutation(&block : Stores::Store -> Nil)
        @mutations << Mutation.new(&block)
        self
      end

      def action(&block : Stores::Store -> Nil)
        @actions << Action.new(&block)
        self
      end

      def track_version(projection_name : String, event_number : Int64)
        @version_track = VersionTrack.new(projection_name, event_number)
        self
      end

      def empty? : Bool
        @operations.empty? && @mutations.empty? && @actions.empty? && @version_track.nil?
      end
    end
  end
end
