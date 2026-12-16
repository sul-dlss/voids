# frozen_string_literal: true

require 'spec_helper'

RSpec.describe Voids::Prepopulation do
  subject(:form) { form_class.new }

  let(:form_class) do
    Class.new(Voids::Base) do
      has_many :images, prepopulate: 2
      has_many :tags, prepopulate: true
      has_many :links
      has_one :author, prepopulate: true
      has_one :photo
    end
  end

  before do
    stub_const('ImageForm', Class.new(Voids::Base) do
      attribute :url, :string
      has_many :captions, prepopulate: true
    end)
    stub_const('CaptionForm', Class.new(Voids::Base) { attribute :text, :string })
    stub_const('TagForm', Class.new(Voids::Base) { attribute :name, :string })
    stub_const('LinkForm', Class.new(Voids::Base) { attribute :url, :string })
    stub_const('AuthorForm', Class.new(Voids::Base) { attribute :name, :string })
    stub_const('PhotoForm', Class.new(Voids::Base) { attribute :url, :string })
  end

  describe '#prepopulate!' do
    it 'returns the form' do
      expect(form.prepopulate!).to be(form)
    end

    it 'builds has_many rows up to the given count' do
      form.prepopulate!

      expect(form.images.size).to eq(2)
      expect(form.images.to_a).to all(be_a(ImageForm))
    end

    it 'builds one has_many row for prepopulate: true' do
      form.prepopulate!

      expect(form.tags.size).to eq(1)
    end

    it 'tops up existing has_many rows without replacing them' do
      form.images_attributes = [{ url: 'a.jpg' }]

      form.prepopulate!

      expect(form.images.map(&:url)).to eq(['a.jpg', nil])
    end

    it 'leaves has_many rows alone when there are already enough' do
      form.images_attributes = [{ url: 'a.jpg' }, { url: 'b.jpg' }, { url: 'c.jpg' }]

      form.prepopulate!

      expect(form.images.map(&:url)).to eq(%w[a.jpg b.jpg c.jpg])
    end

    it 'builds a missing has_one' do
      form.prepopulate!

      expect(form.author).to be_a(AuthorForm)
    end

    it 'keeps an existing has_one' do
      form.author_attributes = { name: 'Ada' }

      form.prepopulate!

      expect(form.author.name).to eq('Ada')
    end

    it 'leaves associations without prepopulate alone' do
      form.prepopulate!

      expect(form.links).to be_empty
      expect(form.photo).to be_nil
    end

    it 'prepopulates nested forms, including rows that were already there' do
      form.images_attributes = [{ url: 'a.jpg', captions_attributes: [{ text: 'A' }, { text: 'B' }] }]

      form.prepopulate!

      expect(form.images.map { |image| image.captions.size }).to eq([2, 1])
    end

    it 'prepopulates associations declared in a parent class' do
      child_class = Class.new(form_class) { has_many :links, prepopulate: 1 }

      child = child_class.new.prepopulate!

      expect([child.images.size, child.links.size]).to eq([2, 1])
    end
  end

  describe 'the prepopulate option' do
    {
      has_many: { valid: [true, false, 1, 3], invalid: [nil, 0, -1, 1.5, 'two'] },
      has_one: { valid: [true, false], invalid: [nil, 1, 'yes'] }
    }.each do |macro, values|
      values[:valid].each do |value|
        it "accepts #{value.inspect} for #{macro}" do
          expect { Class.new(Voids::Base) { public_send(macro, :images, prepopulate: value) } }.not_to raise_error
        end
      end

      values[:invalid].each do |value|
        it "rejects #{value.inspect} for #{macro}" do
          expect { Class.new(Voids::Base) { public_send(macro, :images, prepopulate: value) } }
            .to raise_error(ArgumentError, /prepopulate/)
        end
      end
    end

    it 'does not prepopulate when false' do
      form = Class.new(Voids::Base) do
        has_many :tags, prepopulate: false
        has_one :author, prepopulate: false
      end.new

      form.prepopulate!

      expect([form.tags.size, form.author]).to eq([0, nil])
    end
  end
end
