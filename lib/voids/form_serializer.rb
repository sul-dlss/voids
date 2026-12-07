# frozen_string_literal: true

require 'active_support/time' # ActiveJob's serializers need it outside a Rails app
require 'active_job'

module Voids
  # ActiveJob serializer for Voids forms, so forms can be passed to jobs. Opt in with:
  #
  #   require 'voids/form_serializer'
  #   Rails.application.config.active_job.custom_serializers << Voids::FormSerializer
  #
  # It stores the form's serializable_hash (nested *_attributes included) and class name, and
  # rebuilds the same class. Attribute values go through ActiveJob's own argument serialization,
  # so values that attribute types wouldn't recast (e.g., Dates in an untyped array) keep their types.
  # Subclass to serialize only some forms (override `klass`) or to change what is stored
  # (override `serializable_attributes`).
  class FormSerializer < ActiveJob::Serializers::ObjectSerializer
    def serialize(form)
      super(
        attributes: ActiveJob::Arguments.serialize([serializable_attributes(form)]).first,
        class: form.class.name
      )
    end

    def deserialize(hash)
      # Payloads written before this serializer stored raw attributes, which deserialize unchanged,
      # and a class either as a name or as an ActiveJob-serialized module. Keys are strings once a
      # payload has been through JSON, and symbols before.
      payload = hash.with_indifferent_access
      attributes, form_class = ActiveJob::Arguments.deserialize(payload.values_at(:attributes, :class))
      form_class = form_class.constantize if form_class.is_a?(String)
      form_class.new(attributes)
    end

    # The class of forms this serializer serializes (subclasses included).
    def klass
      Voids::Base
    end

    private

    def serializable_attributes(form)
      form.serializable_hash
    end
  end
end
