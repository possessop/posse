module Posse
  module Projections
    module Projection
      macro included
        Log = ::Log.for(self)

        include JSON::Serializable

        {% schema_type = @type.name.gsub(/::/, ".").stringify %}

        def self.schema_type : String
          {{ schema_type }}
        end
      end
    end
  end
end
