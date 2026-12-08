# frozen_string_literal: true

require 'spec_helper'

RSpec.describe Voids::BlankPruning do
  subject(:form) { form_class.new(keywords_attributes: rows) }

  let(:form_class) do
    Class.new(Voids::Base) do
      has_many :keywords
      prunes_blank :keywords
    end
  end
  let(:rows) { [{ text: 'maps' }, { text: '' }] }

  before do
    stub_const('KeywordForm', Class.new(Voids::Base) { attribute :text, :string })
  end

  it 'removes blank rows before validation' do
    form.valid?

    expect(form.keywords.map(&:text)).to eq(['maps'])
  end

  context 'when all rows are blank' do
    let(:rows) { [{ text: '' }, { text: nil }] }

    it 'removes every row' do
      form.valid?

      expect(form.keywords).to be_empty
    end
  end

  context 'with keep_all_if_all_blank: true' do
    let(:form_class) do
      Class.new(Voids::Base) do
        has_many :keywords
        prunes_blank :keywords, keep_all_if_all_blank: true
      end
    end

    context 'when all rows are blank' do
      let(:rows) { [{ text: '' }, { text: nil }] }

      it 'keeps every row, so presence validations can report them' do
        form.valid?

        expect(form.keywords.size).to eq(2)
      end
    end

    it 'removes blank rows when any row is present' do
      form.valid?

      expect(form.keywords.map(&:text)).to eq(['maps'])
    end
  end

  context 'when the row form defines what blank means' do
    let(:rows) { [{ text: 'maps', role: 'subject' }, { text: '', role: 'subject' }] }

    before do
      stub_const('KeywordForm', Class.new(Voids::Base) do
        attribute :text, :string
        attribute :role, :string

        def empty?
          text.blank?
        end
      end)
    end

    it "uses the row's empty?" do
      form.valid?

      expect(form.keywords.map(&:text)).to eq(['maps'])
    end
  end

  context 'with other before_validation callbacks' do
    let(:form_class) do
      Class.new(Voids::Base) do
        has_many :keywords
        before_validation { keywords.first.text = '' }
        prunes_blank :keywords
      end
    end

    it 'runs in declaration order' do
      form.valid?

      expect(form.keywords).to be_empty
    end
  end

  context 'with a keep_all_if_all_blank proc' do
    subject(:form) { form_class.new(keywords_attributes: [{ text: '' }], fallback_keyword:) }

    let(:form_class) do
      Class.new(Voids::Base) do
        attribute :fallback_keyword, :string
        has_many :keywords
        prunes_blank :keywords, keep_all_if_all_blank: -> { fallback_keyword.blank? }
      end
    end

    context 'when the proc, evaluated on the form, is true' do
      let(:fallback_keyword) { nil }

      it 'keeps every blank row' do
        form.valid?

        expect(form.keywords.size).to eq(1)
      end
    end

    context 'when the proc is false' do
      let(:fallback_keyword) { 'maps' }

      it 'removes the blank rows' do
        form.valid?

        expect(form.keywords).to be_empty
      end
    end
  end
end
