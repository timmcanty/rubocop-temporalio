# frozen_string_literal: true

RSpec.describe RuboCop::Cop::Temporalio::ActivitySingleArgument, :config do
  it "flags execute with multiple positional args" do
    expect_offense(<<~RUBY)
      class MyActivity < Temporalio::Activity::Definition
        def execute(user_id, name, email)
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ Temporal activity `execute` should take a single argument for forward compatibility.
        end
      end
    RUBY
  end

  it "flags execute with two positional args" do
    expect_offense(<<~RUBY)
      class MyActivity < Temporalio::Activity::Definition
        def execute(user_id, name)
        ^^^^^^^^^^^^^^^^^^^^^^^^^^ Temporal activity `execute` should take a single argument for forward compatibility.
        end
      end
    RUBY
  end

  it "does not flag execute with one arg" do
    expect_no_offenses(<<~RUBY)
      class MyActivity < Temporalio::Activity::Definition
        def execute(params)
        end
      end
    RUBY
  end

  it "does not flag execute with no args" do
    expect_no_offenses(<<~RUBY)
      class MyActivity < Temporalio::Activity::Definition
        def execute
        end
      end
    RUBY
  end

  it "does not flag workflow execute" do
    expect_no_offenses(<<~RUBY)
      class MyWorkflow < Temporalio::Workflow::Definition
        def execute(a, b, c)
        end
      end
    RUBY
  end
end
