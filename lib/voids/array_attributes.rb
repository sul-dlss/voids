# frozen_string_literal: true

module Voids
  # Records untyped attributes declared with `array: true` (e.g., `attribute :tags, array: true`), an
  # option ActiveModel would otherwise ignore, so that other features (e.g., Voids::PermittedParams)
  # can tell array attributes from other untyped attributes.
  module ArrayAttributes
    extend ActiveSupport::Concern

    included do
      class_attribute :array_attribute_names, instance_writer: false, default: []
    end

    class_methods do
      def attribute(name, cast_type = nil, **options)
        # ActiveModel rejects array: on typed attributes; leave that to it.
        return super if cast_type && options.key?(:array)

        array = options.delete(:array)
        # Reassign rather than mutate so each class keeps its own list, and so that redeclaring an
        # attribute (e.g., in a subclass) without array: true makes it a scalar.
        self.array_attribute_names =
          array ? array_attribute_names | [name.to_s] : array_attribute_names - [name.to_s]
        super # options no longer includes array:
      end
    end
  end
end
