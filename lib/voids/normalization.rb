# frozen_string_literal: true

module Voids
  # Provides attribute writer normalization via `normalizes`.
  module Normalization
    extend ActiveSupport::Concern

    included do
      class_attribute :_normalizations, instance_writer: false, default: {}
    end

    # Class methods (ActiveSupport::Concern extends including classes with these).
    module ClassMethods
      def normalizes(*names, with:, apply_to_nil: false)
        names.each do |name|
          # Reassign rather than mutate so each class keeps its own registry.
          self._normalizations = _normalizations.merge(name.to_s => { normalizer: with, apply_to_nil: apply_to_nil })

          define_method("#{name}=") do |value|
            normalized_value = self.class.normalize_value_for(name, value)
            super(normalized_value)
          end
        end
      end

      # Strips whitespace and turns blank values into nil.
      def normalizes_whitespace(*names)
        normalizes(*names, with: ->(value) { value.strip.presence })
      end

      # Strips whitespace, turns backslashes (e.g., in a path pasted from Windows) into forward
      # slashes, and turns blank values into nil.
      def normalizes_path(*names)
        normalizes(*names, with: ->(value) { value.strip.tr('\\', '/').presence })
      end

      # Removes blank entries (e.g., the blank option a multiple select submits) from array attributes.
      def normalizes_array_compact_blank(*names)
        normalizes(*names, with: ->(value) { Array(value).compact_blank })
      end

      def normalize_value_for(name, value)
        normalization = _normalizations[name.to_s]
        return value unless normalization

        return value if value.nil? && !normalization[:apply_to_nil]

        normalizer = normalization[:normalizer]
        if normalizer.respond_to?(:call)
          normalizer.call(value)
        else
          value.public_send(normalizer)
        end
      end
    end
  end
end
