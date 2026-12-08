# frozen_string_literal: true

module Voids
  # Builds blank nested forms, so a form renders with empty rows to fill in.
  #
  # Opt in per association with the `prepopulate:` option:
  #
  #   has_many :images, prepopulate: 2    # at least two rows
  #   has_many :tags, prepopulate: true   # at least one row
  #   has_one :author, prepopulate: true  # build the form when missing
  #
  # Then call `form.prepopulate!` before rendering. It tops up has_many rows to the count,
  # builds missing has_one forms, and recurses into every nested form. Rows already present
  # are kept.
  module Prepopulation
    extend ActiveSupport::Concern

    PREPOPULATE_OPTIONS = {
      has_many: ['true, false, or a positive integer',
                 ->(value) { [true, false].include?(value) || (value.is_a?(Integer) && value.positive?) }],
      has_one: ['true or false', ->(value) { [true, false].include?(value) }]
    }.freeze

    class_methods do
      # @param type [Symbol] :has_many or :has_one
      # @param options [Hash] the association's options
      def check_prepopulate_option(type, options)
        return unless options.key?(:prepopulate)

        expected, valid = PREPOPULATE_OPTIONS.fetch(type)
        value = options[:prepopulate]
        return if valid.call(value)

        raise ArgumentError, "prepopulate for #{type} must be #{expected}, got #{value.inspect}"
      end
      private :check_prepopulate_option
    end

    # @return [self]
    def prepopulate!
      self.class.associations.each do |name, association|
        prepopulate_association(name, association[:type])
      end
      prepopulate_nested_forms
      self
    end

    private

    def prepopulate_association(name, type)
      prepopulate = self.class.nested_attributes_options.dig(name, :prepopulate)
      return unless prepopulate

      if type == :has_many
        collection = public_send(name)
        (prepopulate_count(prepopulate) - collection.size).times { collection.build }
      elsif public_send(name).nil?
        public_send(:"build_#{name}")
      end
    end

    def prepopulate_count(prepopulate)
      prepopulate == true ? 1 : prepopulate
    end

    def prepopulate_nested_forms
      self.class.associations.each_key do |name|
        Array(public_send(name)).each(&:prepopulate!)
      end
    end
  end
end
