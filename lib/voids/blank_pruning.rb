# frozen_string_literal: true

module Voids
  # Removes blank (`empty?`) rows from has_many associations before validation, via `prunes_blank`.
  module BlankPruning
    extend ActiveSupport::Concern

    class_methods do
      # @param names [Array<Symbol>] has_many associations
      # @param keep_all_if_all_blank [Boolean, Proc] keep every row when all are blank (so presence
      #   validations can report them); a proc is evaluated on the form
      def prunes_blank(*names, keep_all_if_all_blank: false)
        names.each do |name|
          before_validation do
            rows = public_send(name)
            blank_rows = rows.select(&:empty?)
            next if blank_rows.empty?
            next if blank_rows.size == rows.size && keep_all_rows?(keep_all_if_all_blank)

            public_send("#{name}=", rows - blank_rows)
          end
        end
      end
    end

    private

    def keep_all_rows?(keep_all_if_all_blank)
      keep_all_if_all_blank.respond_to?(:call) ? instance_exec(&keep_all_if_all_blank) : keep_all_if_all_blank
    end
  end
end
