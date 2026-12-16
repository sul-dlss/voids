# frozen_string_literal: true

module Voids
  # An attribute whose default proc has not been evaluated yet.
  #
  # ActiveModel::Dirty#changes_applied rebuilds every attribute from its current value, which
  # evaluates default procs nobody has read. Voids::Base puts one of these in place of each
  # unread proc default instead. It acts as an unchanged attribute, evaluates the proc once
  # (even when it returns nil or false) on first read, and is a fresh object each time changes
  # are applied, so in-place edits never reach the attributes kept for `previous_changes`.
  class LazyDefaultAttribute < ActiveModel::Attribute
    def initialize(name, default, type)
      super(name, nil, type)
      @default = default
      @evaluated = false
    end

    def value_before_type_cast
      unless @evaluated
        # Only mark it evaluated once the proc returns, so a raising default raises again.
        @value_before_type_cast = @default.call
        @evaluated = true
      end
      @value_before_type_cast
    end

    def forgetting_assignment
      @evaluated ? super : self.class.new(name, @default, type)
    end

    # Attributes of immutable types are shared between copies of a form; an unread default
    # must be copied, so each copy evaluates its own default.
    def dup_or_share
      @evaluated ? super : dup
    end

    # Marshal the evaluated value rather than the proc, as ActiveModel does for defaults.
    def marshal_dump
      result = [name, value_before_type_cast, type]
      result << value if defined?(@value)
      result
    end

    def marshal_load(values)
      @name, @value_before_type_cast, @type = values
      @value = values[3] if values.length == 4
      @evaluated = true
    end

    private

    def type_cast(value)
      type.cast(value)
    end
  end
end
