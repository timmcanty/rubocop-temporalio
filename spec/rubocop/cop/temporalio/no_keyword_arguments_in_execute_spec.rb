# frozen_string_literal: true

RSpec.describe RuboCop::Cop::Temporalio::NoKeywordArgumentsInExecute, :config do
  it "flags keyword args in activity execute" do
    expect_offense(<<~RUBY)
      class MyActivity < Temporalio::Activity::Definition
        def execute(user_id:, name:)
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^ Temporal `execute` methods must not use keyword arguments; the SDK forbids them.
        end
      end
    RUBY
  end

  it "flags keyword args in workflow execute" do
    expect_offense(<<~RUBY)
      class MyWorkflow < Temporalio::Workflow::Definition
        def execute(input:)
        ^^^^^^^^^^^^^^^^^^^ Temporal `execute` methods must not use keyword arguments; the SDK forbids them.
        end
      end
    RUBY
  end

  it "flags double-splat kwargs in execute" do
    expect_offense(<<~RUBY)
      class MyActivity < Temporalio::Activity::Definition
        def execute(**kwargs)
        ^^^^^^^^^^^^^^^^^^^^^ Temporal `execute` methods must not use keyword arguments; the SDK forbids them.
        end
      end
    RUBY
  end

  it "does not flag positional args" do
    expect_no_offenses(<<~RUBY)
      class MyActivity < Temporalio::Activity::Definition
        def execute(user_id, name)
        end
      end
    RUBY
  end

  it "does not flag a single hash arg" do
    expect_no_offenses(<<~RUBY)
      class MyActivity < Temporalio::Activity::Definition
        def execute(params)
        end
      end
    RUBY
  end

  it "does not flag execute on a non-temporal class" do
    expect_no_offenses(<<~RUBY)
      class MyJob < ApplicationJob
        def execute(user_id:)
        end
      end
    RUBY
  end
end
