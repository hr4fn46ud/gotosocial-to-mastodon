# frozen_string_literal: true
require 'minitest/autorun'
ENV['GTS_MIGRATOR_LIBRARY_ONLY'] = '1'
require_relative '../import'

class VersionGuardTest < Minitest::Test
  def test_reviewed_releases_are_accepted
    %w(4.7.3 4.7.10 5.0.0 5.0.4).each { |version| assert_nil GtsMigrator.check_version!(version) }
  end

  def test_newer_patch_needs_explicit_option
    %w(4.7.11 5.0.5).each do |version|
      assert_raises(GtsMigrator::Error) { GtsMigrator.check_version!(version) }
      assert_nil GtsMigrator.check_version!(version, allow_newer_patch: true)
    end
  end

  def test_other_series_older_patches_and_forks_are_always_rejected
    %w(4.6.11 4.7.2 5.1.0 5.0.4+glitch 5.1.0-beta.1 5.0.5-rc.1).each do |version|
      assert_raises(GtsMigrator::Error) { GtsMigrator.check_version!(version, allow_newer_patch: true) }
    end
  end
end

class MentionLabelTest < Minitest::Test
  def label(css, href)
    record = { 'status' => { 'mentions' => [
      { 'acct' => 'bob@remote.example', 'url' => 'https://social.remote.example/@bob' },
      { 'acct' => 'carol', 'url' => 'https://source.example/@carol' }
    ] } }
    GtsMigrator::Importer.allocate.mention_label({ 'class' => css, 'href' => href }, record)
  end

  def test_mentions_keep_their_domain
    assert_equal '@bob@remote.example', label('u-url mention', 'https://social.remote.example/@bob')
    assert_equal '@carol@source.example', label('u-url mention', 'https://source.example/@carol')
  end

  def test_hashtags_links_and_unknown_mentions_are_left_alone
    assert_nil label('mention hashtag', 'https://social.remote.example/@bob')
    assert_nil label('', 'https://social.remote.example/@bob')
    assert_nil label('u-url mention', 'https://elsewhere.example/@dave')
  end
end

class RunTest < Minitest::Test
  Existing = Struct.new(:status_id)

  def setup
    active_record = Module.new
    active_record.const_set(:ConnectionNotEstablished, Class.new(StandardError))
    Object.const_set(:ActiveRecord, active_record)
  end

  def teardown
    Object.send(:remove_const, :ActiveRecord)
  end

  # Newest first, as exported. "reply" depends on "broken".
  def importer(opts = {}, cleanup: false)
    records = %w(newest reply broken oldest).map do |id|
      { 'status' => { 'id' => id, 'visibility' => 'public', 'in_reply_to_id' => (id == 'reply' ? 'broken' : nil), 'in_reply_to_account_id' => (id == 'reply' ? 'own' : nil) } }
    end
    archive = Struct.new(:records, :manifest).new(records, { 'source' => { 'account_id' => 'own' } })
    policy = Struct.new(:enabled?).new(cleanup)
    connection = Object.new
    connection.define_singleton_method(:select_value) { |_sql| true }
    connection.define_singleton_method(:execute) { |_sql| nil }
    result = GtsMigrator::Importer.allocate
    { archive: archive, version: '5.0.4', connection: connection, plans: {}, source_ids: records.to_h { |r| [r['status']['id'], r] },
      opts: { apply: true, skip: false, exclude_replies: false }.merge(opts),
      account: Struct.new(:id, :username, :statuses_cleanup_policy).new(1, 'test', policy) }.each do |name, value|
      result.instance_variable_set("@#{name}", value)
    end
    result.define_singleton_method(:plan) do |record|
      parent = record['status']['in_reply_to_id']
      plan(@source_ids[parent]) if parent
      @plans[record['status']['id']] ||= { id: record['status']['id'], record: record, reasons: [], parent: parent, action: 'import' }
    end
    result.define_singleton_method(:ensure_table!) {}
    attempts = @attempts = []
    result.define_singleton_method(:import_one) do |item|
      attempts << item[:id]
      raise 'encoder failed' if item[:id] == 'broken'
      item[:target_ids] = [1]
    end
    result
  end

  def run_importer(subject)
    error = nil
    _stdout, stderr = capture_io { error = assert_raises(GtsMigrator::Error) { subject.run } }
    [error, stderr]
  end

  def test_failure_stops_by_default_and_names_the_post
    error, = run_importer(importer)
    assert_match(/Post broken failed: RuntimeError: encoder failed/, error.message)
    assert_equal %w(newest broken), @attempts
  end

  def test_continue_on_error_imports_the_rest_but_not_orphans
    error, stderr = run_importer(importer({ continue_on_error: true }))
    assert_equal %w(newest broken oldest), @attempts
    assert_match(/2 of 4 source posts were not imported: broken, reply/, error.message)
    assert_match(/Failed: reply: its parent post failed/, stderr)
  end

  def test_automated_deletion_blocks_apply_and_warns_in_preview
    error, = run_importer(importer({}, cleanup: true))
    assert_match(/automated post deletion/, error.message)
    assert_empty @attempts
    stdout, stderr = capture_io { importer({ apply: false }, cleanup: true).run }
    assert_equal ['automated_post_deletion_enabled'], JSON.parse(stdout)['warnings']
    assert_match(/Warning: .*automated post deletion/, stderr)
  end
end
