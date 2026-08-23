module Posse
  module Projectors
    module Stores
      module Store
        abstract def commit(multi : Posse::Projectors::Multi) : Nil
        abstract def transaction(&block : Posse::Projectors::Stores::Store -> Nil) : Nil

        abstract def version(projection_name : String) : Int64?

        abstract def fetch(key : String, type : T.class) forall T
        abstract def exists?(key : String) : Bool

        abstract def insert(key : String, value : JSON::Any) : Nil
        abstract def upsert(key : String, value : JSON::Any) : Nil
        abstract def delete(key : String) : Nil
      end
    end
  end
end
