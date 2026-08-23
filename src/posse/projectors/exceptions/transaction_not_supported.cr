module Posse
  module Projectors
    module Exceptions
      class TransactionNotSupported < Exception
        def initialize(message : String)
          super(message)
        end
      end
    end
  end
end
