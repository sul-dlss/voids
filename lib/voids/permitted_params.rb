# frozen_string_literal: true

module Voids
  # Strong parameters for form objects in Rails apps. Opt in with `include Voids::PermittedParams`.
  #
  #   class WorkForm < Voids::Base
  #     include Voids::PermittedParams
  #
  #     attribute :title, :string
  #     has_many :contributors
  #   end
  #
  #   WorkForm.permitted_params # => [:title, { contributors_attributes: [...] }]
  #   WorkForm.params_from(params, required: true) # in a controller
  #
  # Nested forms are listed with their own permitted params when they include this module too.
  # This module doesn't depend on Action Controller; params_from works with ActionController::Parameters.
  module PermittedParams
    extend ActiveSupport::Concern

    # Class methods (ActiveSupport::Concern extends including classes with these), so classes can
    # override them and call super.
    module ClassMethods
      # Override to keep attributes from being permitted (e.g., an identifier).
      # @return [Array<Symbol, String>]
      def immutable_attributes
        []
      end

      # @return [Array] the permitted params, for `permit`
      def permitted_params
        user_editable_attributes + nested_association_attributes
      end

      # Reads the form's submitted params. Uses `permit` rather than `expect`, which drops the indexed
      # nested hashes that `fields_for` submits.
      # @param params [ActionController::Parameters]
      # @param required [Boolean] whether absent form params are an error (as with `params.require`)
      #   rather than empty
      # @raise [ActionController::ParameterMissing] if required form params are absent, or if the
      #   form params are not a hash (e.g., `work=invalid`)
      def params_from(params, required: false)
        param_key = model_name.param_key
        form_params = required ? params.require(param_key) : params.fetch(param_key, {})
        raise parameter_missing(param_key) unless form_params.respond_to?(:permit)

        form_params.permit(permitted_params)
      end

      private

      # Attributes declared with `array: true` are permitted as arrays.
      def user_editable_attributes
        (attribute_names.map(&:to_sym) - immutable_attributes.map(&:to_sym)).map do |attribute_name|
          array_attribute_names.include?(attribute_name.to_s) ? { attribute_name => [] } : attribute_name
        end
      end

      # Nested forms that don't include PermittedParams aren't user-editable and are left out.
      # `_destroy` is permitted where the association allows destroying nested forms.
      def nested_association_attributes
        associations.filter_map do |association_name, association|
          target_class = association[:class_name].constantize
          next unless target_class.respond_to?(:permitted_params)

          nested_params = target_class.permitted_params
          nested_params += [:_destroy] if nested_attributes_options.dig(association_name, :allow_destroy)
          { "#{association_name}_attributes": nested_params }
        end
      end

      def parameter_missing(param_key)
        return ArgumentError.new("param is missing or not a hash: #{param_key}") unless defined?(ActionController)

        ActionController::ParameterMissing.new(param_key)
      end
    end
  end
end
