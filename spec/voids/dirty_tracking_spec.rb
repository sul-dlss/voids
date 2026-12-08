# frozen_string_literal: true

require 'spec_helper'

RSpec.describe 'Dirty tracking' do
  describe 'default values' do
    let(:form_class) do
      calls = default_calls
      Class.new(Voids::Base) do
        attribute :title, :string
        attribute :token, :string, default: lambda {
          calls << :called
          "token-#{calls.size}"
        }
      end
    end
    let(:default_calls) { [] }

    it 'does not evaluate an unread default when the form is built' do
      form_class.new(title: 'hello')

      expect(default_calls).to be_empty
    end

    it 'evaluates the default once, when first read' do
      form = form_class.new(title: 'hello')

      expect([form.token, form.token]).to eq(%w[token-1 token-1])
      expect(default_calls.size).to eq(1)
    end

    it 'does not report an unread default as changed' do
      form = form_class.new(title: 'hello')

      expect(form.changed?).to be(false)
      form.token

      expect(form.changed?).to be(false)
    end

    it 'still tracks changes to an attribute with a default' do
      form = form_class.new(title: 'hello')

      form.token = 'other'

      expect(form.changes).to eq('token' => %w[token-1 other])
    end

    it 'does not evaluate an unread default when attributes are assigned again' do
      form = form_class.new(title: 'hello')

      form.assign_attributes(title: 'again')

      expect(default_calls).to be_empty
      expect(form.token).to eq('token-1')
    end

    it 'keeps in-place changes to a default out of previous_changes' do
      form = form_class.new(title: 'hello')

      form.token << '-edited'

      expect(form.changes).to eq('token' => %w[token-1 token-1-edited])
      expect(form.previous_changes).to eq('title' => [nil, 'hello'])
    end

    it 'keeps in-place changes to a literal default out of previous_changes' do
      literal_class = Class.new(Voids::Base) do
        attribute :title, :string
        attribute :status, :string, default: 'draft'
      end
      form = literal_class.new(title: 'hello')

      form.status << 'ed'

      expect(form.changes).to eq('status' => %w[draft drafted])
      expect(form.previous_changes).to eq('title' => [nil, 'hello'])
    end

    it 'gives a duplicated form its own unread default' do
      calls = []
      sequence_class = Class.new(Voids::Base) do
        attribute :title, :string
        attribute :sequence, :integer, default: -> { (calls << :called).size }
      end
      original = sequence_class.new(title: 'hello')
      copy = original.dup

      expect([original.sequence, copy.sequence]).to eq([1, 2])
    end

    it 'raises again on the next read when the default raised' do
      raising_class = Class.new(Voids::Base) do
        attribute :title, :string
        attribute :token, :string, default: -> { raise ArgumentError, 'unavailable' }
      end
      form = raising_class.new(title: 'hello')

      expect { form.token }.to raise_error(ArgumentError)
      expect { form.token }.to raise_error(ArgumentError)
    end

    it 'survives Marshal with unread and read defaults' do
      stub_const('MarshalledForm', Class.new(Voids::Base) do
        attribute :title, :string
        attribute :token, :string, default: -> { 'token' }
        attribute :flag, :boolean, default: -> { false }
      end)
      unread = MarshalledForm.new(title: 'hello')
      read = MarshalledForm.new(title: 'hello').tap(&:token).tap(&:flag)

      expected = { 'title' => 'hello', 'token' => 'token', 'flag' => false }
      expect(Marshal.load(Marshal.dump(unread)).attributes).to eq(expected)
      expect(Marshal.load(Marshal.dump(read)).attributes).to eq(expected)
    end

    it 'evaluates a falsy default once and tracks changes to it' do
      calls = []
      falsy_class = Class.new(Voids::Base) do
        attribute :title, :string
        attribute :flag, :boolean, default: lambda {
          calls << :called
          false
        }
      end
      form = falsy_class.new(title: 'hello')

      form.flag = true

      expect([form.flag_was, form.flag_changed?]).to eq([false, true])
      expect([form.changes, form.changes]).to all(eq('flag' => [false, true]))
      expect(calls.size).to eq(1)
    end
  end

  it 'tracks attribute changes' do
    form_class = Class.new(Voids::Base) do
      attribute :title, :string
    end

    form = form_class.new(title: 'original')
    form.title = 'changed'

    expect(form.title_changed?).to be(true)
  end

  it 'tracks previous value' do
    form_class = Class.new(Voids::Base) do
      attribute :title, :string
    end

    form = form_class.new(title: 'original')
    form.title = 'changed'

    expect(form.title_was).to eq('original')
  end

  it 'provides changes hash' do
    form_class = Class.new(Voids::Base) do
      attribute :title, :string
      attribute :content, :string
    end

    form = form_class.new(title: 'original', content: 'original content')
    form.title = 'changed'

    expect(form.changes).to eq('title' => %w[original changed])
  end

  it 'clears changes after assign_attributes' do
    form_class = Class.new(Voids::Base) do
      attribute :title, :string
    end

    form = form_class.new(title: 'original')
    form.title = 'changed'
    form.assign_attributes(title: 'new')

    expect(form.changed?).to be(false)
  end

  it 'clears changes after assign_attributes when changes_applied is true' do
    form_class = Class.new(Voids::Base) do
      attribute :title, :string
    end

    form = form_class.new(title: 'original')
    form.title = 'changed'
    form.assign_attributes({ title: 'new' }, changes_applied: true)

    expect(form.changed?).to be(false)
  end

  it 'preserves earlier changes when changes_applied is false' do
    form_class = Class.new(Voids::Base) do
      attribute :title, :string
      attribute :content, :string
    end

    form = form_class.new(title: 'original', content: 'original content')
    form.title = 'changed'
    form.assign_attributes({ content: 'new content' }, changes_applied: false)

    expect(form.title_was).to eq('original')
  end

  it 'records the assignment as a change when changes_applied is false' do
    form_class = Class.new(Voids::Base) do
      attribute :title, :string
    end

    form = form_class.new(title: 'original')
    form.assign_attributes({ title: 'new' }, changes_applied: false)

    expect(form.changes).to eq('title' => %w[original new])
  end

  it 'detects if any attributes changed' do
    form_class = Class.new(Voids::Base) do
      attribute :title, :string
    end

    form = form_class.new(title: 'original')

    expect(form.changed?).to be(false)
  end
end
