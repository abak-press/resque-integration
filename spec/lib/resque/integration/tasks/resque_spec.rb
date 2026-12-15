# frozen_string_literal: true

require 'rake'
require 'spec_helper'

Rails.application.load_tasks

describe 'resque.rake' do
  describe '#expire' do
    let(:invoke_task) do
      Rake::Task['resque:expire'].reenable
      Rake::Task['resque:expire'].invoke
    end

    let(:redis) { double('Redis') }

    let(:retry_key1) { 'resque:resque-retry:test_1' }
    let(:retry_key2) { 'resque:resque-retry:test_2' }
    let(:other_key) { 'some:other:key' }

    before do
      allow(Redis).to receive(:current).and_return(redis)
    end

    it 'does not set expiration for keys outside retry namespace' do
      expect(redis).to receive(:scan).
        with(0, count: 10_000, match: 'resque:resque-retry:*').
        and_return(['0', [retry_key1, retry_key2]])

      expect(redis).to receive(:pipelined) do |&block|
        expect(redis).to receive(:expire).with(retry_key1, 3600)
        expect(redis).to receive(:expire).with(retry_key2, 3600)
        expect(redis).not_to receive(:expire).with(other_key, 3600)

        block.call
      end

      invoke_task
    end
  end
end
