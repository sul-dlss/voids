# frozen_string_literal: true

module Voids
  # Array-like proxy for form associations.
  class AssociationProxy
    include Enumerable

    def initialize(class_name)
      @class_name = class_name
      @records = []
      @records_by_id = {}
    end

    # A copy (e.g., from `dup`) gets its own records, so changing one collection doesn't change the other.
    def initialize_copy(source)
      super
      @records = source.to_a.dup
      @records_by_id = @records_by_id.dup
    end

    def new(attributes = {})
      form_class = @class_name.constantize
      instance = form_class.new(attributes)
      push(instance)
      instance
    end

    def build(attributes = {})
      new(attributes)
    end

    def find_by_id(id)
      @records_by_id[id.to_s]
    end

    def find_by(attribute, value)
      return @records_by_id[value.to_s] if attribute.to_s == 'id' && @records_by_id.key?(value.to_s)

      @records.find do |record|
        record.respond_to?(attribute) && record.public_send(attribute).to_s == value.to_s
      end
    end

    def push(record)
      @records << record
      @records_by_id[record.id.to_s] = record if record.respond_to?(:id) && record.id.present?
      self
    end
    alias << push

    def each(&)
      @records.each(&)
    end

    def size
      @records.size
    end
    alias length size
    alias count size

    def empty?
      @records.empty?
    end

    def any?(&block)
      return @records.any? unless block

      @records.any?(&block)
    end

    def reverse
      @records.reverse
    end

    def [](index)
      @records[index]
    end

    def last(...)
      @records.last(...)
    end

    # As on ActiveRecord collections, these return arrays (and take arrays, or another collection).
    %i[- + & |].each do |operator|
      define_method(operator) { |other| @records.public_send(operator, other) }
    end

    # Removes the given records from the collection.
    # @return [Array] the removed records
    def delete(*records)
      records = records.flatten
      @records -= records
      reindex
      records
    end

    def clear
      @records.clear
      @records_by_id.clear
    end

    def replace(records)
      clear
      Array(records).each { |record| push(record) }
      self
    end

    def to_a
      @records
    end

    def to_ary
      @records
    end

    def persisted?
      false
    end

    def valid?(context = nil)
      @records.all? { it.valid?(context) }
    end

    def errors
      @records.flat_map(&:errors)
    end

    private

    # Rebuilds the id index from the records, the later of two records sharing an id winning, as with push.
    def reindex
      @records_by_id = @records.each_with_object({}) do |record, index|
        index[record.id.to_s] = record if record.respond_to?(:id) && record.id.present?
      end
    end
  end
end
