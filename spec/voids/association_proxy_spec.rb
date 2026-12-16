# frozen_string_literal: true

require 'spec_helper'

RSpec.describe Voids::AssociationProxy do
  let(:form_class) do
    Class.new(Voids::Base) do
      attribute :url, :string
    end
  end

  before do
    stub_const('ItemForm', form_class)
  end

  describe '#new' do
    it 'creates a new form instance' do
      proxy = described_class.new('ItemForm')

      item = proxy.new(url: 'https://example.com')

      expect(item).to be_a(ItemForm)
    end

    it 'adds the instance to the collection' do
      proxy = described_class.new('ItemForm')

      proxy.new(url: 'https://example.com')

      expect(proxy.count).to eq(1)
    end

    it 'passes attributes to the form' do
      proxy = described_class.new('ItemForm')

      item = proxy.new(url: 'https://example.com')

      expect(item.url).to eq('https://example.com')
    end
  end

  describe '#build' do
    it 'is an alias for new' do
      proxy = described_class.new('ItemForm')

      item = proxy.build(url: 'https://example.com')

      expect(item).to be_a(ItemForm)
    end
  end

  describe '#push' do
    it 'adds a record to the collection' do
      proxy = described_class.new('ItemForm')
      item = ItemForm.new(url: 'https://example.com')

      proxy.push(item)

      expect(proxy.count).to eq(1)
    end

    it 'returns self for chaining' do
      proxy = described_class.new('ItemForm')
      item = ItemForm.new(url: 'https://example.com')

      result = proxy.push(item)

      expect(result).to eq(proxy)
    end
  end

  describe '#<<' do
    it 'is an alias for push' do
      proxy = described_class.new('ItemForm')
      item = ItemForm.new(url: 'https://example.com')

      proxy << item

      expect(proxy.count).to eq(1)
    end
  end

  describe '#each' do
    it 'iterates over the collection' do
      proxy = described_class.new('ItemForm')
      proxy.new(url: 'first')
      proxy.new(url: 'second')

      urls = proxy.map(&:url)

      expect(urls).to eq(%w[first second])
    end
  end

  describe '#size' do
    it 'returns the number of items' do
      proxy = described_class.new('ItemForm')
      proxy.new(url: 'first')
      proxy.new(url: 'second')

      expect(proxy.size).to eq(2)
    end
  end

  describe '#count' do
    it 'is an alias for size' do
      proxy = described_class.new('ItemForm')
      proxy.new(url: 'first')

      expect(proxy.count).to eq(1)
    end
  end

  describe '#length' do
    it 'is an alias for size' do
      proxy = described_class.new('ItemForm')
      proxy.new(url: 'first')

      expect(proxy.length).to eq(1)
    end
  end

  describe '#empty?' do
    it 'returns true when collection is empty' do
      proxy = described_class.new('ItemForm')

      expect(proxy.empty?).to be(true)
    end

    it 'returns false when collection has items' do
      proxy = described_class.new('ItemForm')
      proxy.new(url: 'first')

      expect(proxy.empty?).to be(false)
    end
  end

  describe '#any?' do
    it 'returns false when collection is empty' do
      proxy = described_class.new('ItemForm')

      expect(proxy.any?).to be(false)
    end

    it 'returns true when collection has items' do
      proxy = described_class.new('ItemForm')
      proxy.new(url: 'first')

      expect(proxy.any?).to be(true)
    end

    it 'supports block form' do
      proxy = described_class.new('ItemForm')
      proxy.new(url: 'first')
      proxy.new(url: nil)

      expect(proxy.any? { |item| item.url.nil? }).to be(true)
    end
  end

  describe '#[]' do
    it 'returns item at index' do
      proxy = described_class.new('ItemForm')
      proxy.new(url: 'first')
      proxy.new(url: 'second')

      expect(proxy[1].url).to eq('second')
    end
  end

  describe '#clear' do
    it 'removes all items from collection' do
      proxy = described_class.new('ItemForm')
      proxy.new(url: 'first')
      proxy.new(url: 'second')

      proxy.clear

      expect(proxy.count).to eq(0)
    end
  end

  describe '#replace' do
    it 'replaces records and returns self' do
      proxy = described_class.new('ItemForm')
      original = proxy.new(url: 'first')
      replacement = ItemForm.new(url: 'second')

      result = proxy.replace([replacement])

      expect(result).to eq(proxy)
      expect(proxy.to_a).to eq([replacement])
      expect(proxy.to_a).not_to include(original)
    end

    it 'clears records when passed nil' do
      proxy = described_class.new('ItemForm')
      proxy.new(url: 'first')

      proxy.replace(nil)

      expect(proxy).to be_empty
    end
  end

  describe '#to_a' do
    it 'returns the underlying array' do
      proxy = described_class.new('ItemForm')
      item1 = proxy.new(url: 'first')
      item2 = proxy.new(url: 'second')

      expect(proxy.to_a).to eq([item1, item2])
    end
  end

  describe '#reverse' do
    it 'returns records in reverse order' do
      proxy = described_class.new('ItemForm')
      first = proxy.new(url: 'first')
      second = proxy.new(url: 'second')

      expect(proxy.reverse).to eq([second, first])
      # Keep default forward iteration behavior unchanged.
      expect(proxy.to_a).to eq([first, second])
    end
  end

  describe '#valid?' do
    subject(:proxy) { described_class.new('ValidForm') }

    let(:valid_form_class) do
      Class.new(Voids::Base) do
        attribute :url, :string
        validates :url, presence: true
        validates :url, format: { with: /\Ahttps:.+/, message: 'must be HTTPS' }, on: :final_setup
      end
    end

    before do
      stub_const('ValidForm', valid_form_class)

      proxy.new(url: 'https://example.com')
    end

    context 'when all items are valid' do
      it { is_expected.to be_valid }
    end

    context 'when validation context is set' do
      before { proxy.new(url: 'http://example.com') }

      it 'returns false' do
        expect(proxy.valid?(:final_setup)).to be false
      end
    end

    context 'when any item is invalid' do
      before { proxy.new(url: nil) }

      it { is_expected.not_to be_valid }
    end
  end

  describe 'collection methods, as on ActiveRecord collections' do
    let(:proxy) { described_class.new('ItemForm') }
    let!(:one) { proxy.new(url: 'one') }
    let!(:two) { proxy.new(url: 'two') }
    let!(:three) { proxy.new(url: 'three') }

    it 'subtracts records, returning an array' do
      expect(proxy - [two]).to eq([one, three])
    end

    it 'combines with +, &, and |, returning arrays' do
      expect(proxy + [one]).to eq([one, two, three, one])
      expect(proxy & [three, one]).to eq([one, three])
      expect(proxy | [one]).to eq([one, two, three])
    end

    it 'deletes records from the collection, returning them' do
      expect(proxy.delete(one, three)).to eq([one, three])
      expect(proxy.to_a).to eq([two])
    end

    it 'returns the last record or records' do
      expect(proxy.last).to be(three)
      expect(proxy.last(2)).to eq([two, three])
    end

    it 'rejects operands that are not arrays, as ActiveRecord collections do' do
      expect { proxy - nil }.to raise_error(TypeError)
      expect { proxy - one }.to raise_error(TypeError)
      expect(proxy - described_class.new('ItemForm').push(two)).to eq([one, three])
    end

    it 'keeps finding a surviving record by id after deleting another with the same id' do
      stub_const('IdentifiedForm', Class.new(Voids::Base) { attribute :id, :integer })
      identified = described_class.new('IdentifiedForm')
      first = identified.new(id: 1)
      second = identified.new(id: 1)
      copy = identified.dup

      copy.delete(second)

      expect(copy.find_by_id(1)).to be(first)
      expect(identified.find_by_id(1)).to be(second)
    end

    it 'makes a copy with its own records when duplicated' do
      copy = proxy.dup

      copy << ItemForm.new(url: 'four')
      copy.delete(one)

      expect(proxy.map(&:url)).to eq(%w[one two three])
      expect(copy.map(&:url)).to eq(%w[two three four])
    end
  end
end
