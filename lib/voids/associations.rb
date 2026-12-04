# frozen_string_literal: true

module Voids
  # Association declarations for form objects (`has_one` / `has_many`)
  module Associations
    extend ActiveSupport::Concern

    ON_ASSIGN_OPTIONS = %i[merge replace].freeze

    included do
      class_attribute :associations, default: {}
    end

    class_methods do
      # Declares one or more has_one associations sharing the given options.
      def has_one(*names, class_name: nil, **)
        each_association_name(names, class_name) { |name| define_has_one(name, class_name:, **) }
      end

      # Declares one or more has_many associations sharing the given options.
      #
      # `on_assign:` controls what `<name>_attributes=` does with the rows already present:
      # `:merge` (the default) updates rows by primary key and appends the rest, as
      # ActiveRecord does; `:replace` discards them first, so the assigned rows become the
      # whole collection.
      def has_many(*names, class_name: nil, **)
        each_association_name(names, class_name) { |name| define_has_many(name, class_name:, **) }
      end

      private

      def each_association_name(names, class_name, &)
        raise ArgumentError, 'class_name can only be given for a single association' if class_name && names.size > 1

        names.each(&)
      end

      def define_has_one(name, class_name: nil, primary_key: :id, **options)
        raise ArgumentError, 'on_assign is only supported for has_many' if options.key?(:on_assign)

        check_prepopulate_option(:has_one, options)

        association_class_name = class_name || "#{name.to_s.camelize}Form"

        self.associations = associations.merge(
          name.to_s => { type: :has_one, class_name: association_class_name, primary_key: primary_key.to_s }
        )

        attr_reader name

        define_method("#{name}=") do |value|
          instance_variable_set("@#{name}", value)
        end

        define_method("build_#{name}") do |attributes = {}|
          form_class = association_class_name.constantize
          instance = form_class.new(attributes)
          instance_variable_set("@#{name}", instance)
          instance
        end

        accepts_nested_attributes_for(name, primary_key: primary_key, **options)
      end

      def define_has_many(name, class_name: nil, primary_key: :id, **options)
        on_assign = options.fetch(:on_assign, :merge)
        unless ON_ASSIGN_OPTIONS.include?(on_assign)
          raise ArgumentError, "on_assign must be one of #{ON_ASSIGN_OPTIONS.inspect}, got #{on_assign.inspect}"
        end

        check_prepopulate_option(:has_many, options)

        association_class_name = class_name || "#{name.to_s.singularize.camelize}Form"

        self.associations = associations.merge(
          name.to_s => { type: :has_many, class_name: association_class_name, primary_key: primary_key.to_s }
        )

        define_method(name) do
          ivar = "@#{name}"
          unless instance_variable_defined?(ivar)
            instance_variable_set(ivar, AssociationProxy.new(association_class_name))
          end
          instance_variable_get(ivar)
        end

        define_method("#{name}=") do |value|
          public_send(name).replace(value)
        end

        accepts_nested_attributes_for(name, primary_key:, **options)
      end
    end
  end
end
