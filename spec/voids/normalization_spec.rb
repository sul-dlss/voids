# frozen_string_literal: true

require 'spec_helper'

RSpec.describe Voids::Normalization do
  let(:form_class) do
    Class.new(Voids::Base) do
      attribute :email, :string
      attribute :phone, :string
      attribute :name, :string
    end
  end

  describe '.normalizes' do
    describe 'with proc normalizer' do
      it 'applies normalization on assignment' do
        form_class.normalizes :email, with: ->(email) { email.strip.downcase }
        form = form_class.new(email: ' TEST@EXAMPLE.COM ')

        expect(form.email).to eq('test@example.com')
      end

      it 'is idempotent when applied multiple times' do
        form_class.normalizes :email, with: ->(email) { email.strip.downcase }
        form = form_class.new(email: ' TEST@EXAMPLE.COM ')

        form.email = form.email
        form.email = form.email

        expect(form.email).to eq('test@example.com')
      end

      it 'applies normalization on re-assignment' do
        form_class.normalizes :email, with: ->(email) { email.strip.downcase }
        form = form_class.new(email: 'test@example.com')

        form.email = ' UPDATED@EXAMPLE.COM '

        expect(form.email).to eq('updated@example.com')
      end
    end

    describe 'in more than one class' do
      it 'keeps each class its own normalizer for the same attribute' do
        downcasing_class = Class.new(Voids::Base) do
          attribute :email, :string
          normalizes :email, with: :downcase
        end
        upcasing_class = Class.new(Voids::Base) do
          attribute :email, :string
          normalizes :email, with: :upcase
        end

        expect(downcasing_class.new(email: 'Test@Example.com').email).to eq('test@example.com')
        expect(upcasing_class.new(email: 'Test@Example.com').email).to eq('TEST@EXAMPLE.COM')
      end

      it 'inherits normalizers without sharing new ones with the parent' do
        parent_class = Class.new(Voids::Base) do
          attribute :email, :string
          attribute :name, :string
          normalizes :email, with: :downcase
        end
        child_class = Class.new(parent_class) do
          normalizes :name, with: :strip
        end

        expect(child_class.new(email: 'A@B.C', name: ' Ada ').attributes)
          .to include('email' => 'a@b.c', 'name' => 'Ada')
        expect(parent_class.new(name: ' Ada ').name).to eq(' Ada ')
      end
    end

    describe 'with symbol normalizer' do
      it 'calls the method on the value' do
        form_class.normalizes :email, with: :downcase
        form = form_class.new(email: 'TEST@EXAMPLE.COM')

        expect(form.email).to eq('test@example.com')
      end
    end

    describe 'with multiple attributes' do
      it 'applies normalization to all specified attributes' do
        form_class.normalizes :email, :name, with: ->(value) { value.strip.downcase }
        form = form_class.new(email: ' TEST@EXAMPLE.COM ', name: ' JOHN DOE ')

        expect(form.email).to eq('test@example.com')
        expect(form.name).to eq('john doe')
      end
    end

    describe 'with apply_to_nil: false' do
      it 'does not apply normalization to nil values' do
        form_class.normalizes :email, with: ->(email) { email.strip.downcase }
        form = form_class.new(email: nil)

        expect(form.email).to be_nil
      end
    end

    describe 'with apply_to_nil: true' do
      it 'applies normalization to nil values' do
        form_class.normalizes :email, with: ->(email) { email || 'default@example.com' }, apply_to_nil: true
        form = form_class.new(email: nil)

        expect(form.email).to eq('default@example.com')
      end
    end

    describe 'complex normalization' do
      it 'handles chained operations' do
        form_class.normalizes :phone, with: ->(phone) { phone.delete('^0-9').delete_prefix('1') }
        form = form_class.new(phone: '1-555-123-4567')

        expect(form.phone).to eq('5551234567')
      end

      it 'is idempotent for complex normalizations' do
        form_class.normalizes :phone, with: ->(phone) { phone.delete('^0-9').delete_prefix('1') }
        form = form_class.new(phone: '1-555-123-4567')

        form.phone = form.phone
        form.phone = form.phone

        expect(form.phone).to eq('5551234567')
      end
    end

    describe 'integration with assign_attributes' do
      it 'applies normalization when using assign_attributes' do
        form_class.normalizes :email, with: ->(email) { email.strip.downcase }
        form = form_class.new

        form.assign_attributes(email: ' TEST@EXAMPLE.COM ')

        expect(form.email).to eq('test@example.com')
      end
    end

    describe 'integration with from_model' do
      it 'applies normalization when loading from model' do
        model = Struct.new(:email).new(' TEST@EXAMPLE.COM ')
        form_class.normalizes :email, with: ->(email) { email.strip.downcase }
        form = form_class.new

        form.from_model(model)

        expect(form.email).to eq('test@example.com')
      end
    end
  end

  describe '.normalizes_whitespace' do
    it 'strips whitespace and turns blank values into nil' do
      form_class.normalizes_whitespace :email, :name

      expect(form_class.new(email: ' a@example.com ', name: '  ')).to have_attributes(email: 'a@example.com', name: nil)
    end
  end

  describe '.normalizes_path' do
    it 'strips whitespace, turns backslashes into slashes, and turns blank values into nil' do
      form_class.normalizes_path :email, :name

      form = form_class.new(email: ' \\\\dor\\staging/x ', name: ' ')

      expect(form).to have_attributes(email: '//dor/staging/x', name: nil)
    end
  end

  describe '.normalizes_array_compact_blank' do
    it 'removes blank entries, such as the blank option a multiple select submits' do
      array_form_class = Class.new(Voids::Base) do
        attribute :tags, array: true
        normalizes_array_compact_blank :tags
      end

      expect(array_form_class.new(tags: ['', 'maps', nil]).tags).to eq(['maps'])
    end
  end
end
