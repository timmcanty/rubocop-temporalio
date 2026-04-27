# frozen_string_literal: true

RSpec.describe RuboCop::Cop::Temporalio::ActivityTimeoutRequired, :config do
  it "flags execute_activity with no timeout" do
    expect_offense(<<~RUBY)
      Temporalio::Workflow.execute_activity(MyActivity, args)
      ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ `execute_activity` must include `schedule_to_close_timeout:` or `start_to_close_timeout:`.
    RUBY
  end

  it "flags execute_local_activity with no timeout" do
    expect_offense(<<~RUBY)
      Temporalio::Workflow.execute_local_activity(MyActivity)
      ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ `execute_local_activity` must include `schedule_to_close_timeout:` or `start_to_close_timeout:`.
    RUBY
  end

  it "does not flag when schedule_to_close_timeout is present" do
    expect_no_offenses(<<~RUBY)
      Temporalio::Workflow.execute_activity(MyActivity, args, schedule_to_close_timeout: 300)
    RUBY
  end

  it "does not flag when start_to_close_timeout is present" do
    expect_no_offenses(<<~RUBY)
      Temporalio::Workflow.execute_activity(MyActivity, args, start_to_close_timeout: 60)
    RUBY
  end

  it "does not flag when both timeouts are present" do
    expect_no_offenses(<<~RUBY)
      Temporalio::Workflow.execute_activity(
        MyActivity, args,
        schedule_to_close_timeout: 300,
        start_to_close_timeout: 60
      )
    RUBY
  end

  it "does not flag execute_activity on a non-Temporal receiver" do
    expect_no_offenses(<<~RUBY)
      WorkflowHelper.execute_activity(MyActivity)
    RUBY
  end
end
