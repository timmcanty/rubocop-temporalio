# frozen_string_literal: true

RSpec.describe RuboCop::Cop::Temporalio::QueryHandlerNoSideEffects, :config do
  it "flags ivar assignment inside a workflow_query method" do
    expect_offense(<<~RUBY)
      class MyWorkflow < Temporalio::Workflow::Definition
        workflow_query
        def status
          @count = 1
          ^^^^^^^^^^ Query handler `status` must not mutate state; query handlers must be read-only.
        end
      end
    RUBY
  end

  it "flags op-assign (+=) inside a workflow_query method" do
    expect_offense(<<~RUBY)
      class MyWorkflow < Temporalio::Workflow::Definition
        workflow_query
        def status
          @count += 1
          ^^^^^^^^^^^ Query handler `status` must not mutate state; query handlers must be read-only.
        end
      end
    RUBY
  end

  it "does not flag ivar read inside a workflow_query method" do
    expect_no_offenses(<<~RUBY)
      class MyWorkflow < Temporalio::Workflow::Definition
        workflow_query
        def status
          @count
        end
      end
    RUBY
  end

  it "does not flag ivar assignment in a regular (non-query) method" do
    expect_no_offenses(<<~RUBY)
      class MyWorkflow < Temporalio::Workflow::Definition
        def execute
          @count = 1
        end
      end
    RUBY
  end

  it "does not flag ivar assignment outside a workflow class" do
    expect_no_offenses(<<~RUBY)
      class MyService
        def query
          @count = 1
        end
      end
    RUBY
  end
end
