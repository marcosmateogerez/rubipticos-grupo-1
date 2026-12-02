require "test_helper"
require "rake"

class AdminTaskTest < ActiveSupport::TestCase
  setup do
    Rails.application.load_tasks if Rake::Task.tasks.empty?
    @task = Rake::Task["admin:create"]
    @task.reenable
  end

  teardown do
    ENV.delete("EMAIL")
    ENV.delete("PASSWORD")
  end

  test "crea un administrador con el email y la contraseña recibidos" do
    ENV["EMAIL"] = "nueva@rubipticos.test"
    ENV["PASSWORD"] = "segura1234"

    assert_difference "User.admin.count", 1 do
      assert_output(/Administrador creado/) { @task.invoke }
    end
    assert User.find_by(email_address: "nueva@rubipticos.test").authenticate("segura1234")
  end

  test "sin email ni contraseña no crea nada y termina con error" do
    assert_no_difference "User.count" do
      assert_raises(SystemExit) { capture_io { @task.invoke } }
    end
  end

  test "con un email que ya existe no crea nada" do
    ENV["EMAIL"] = users(:admin).email_address
    ENV["PASSWORD"] = "segura1234"

    assert_no_difference "User.count" do
      assert_raises(SystemExit) { capture_io { @task.invoke } }
    end
  end
end
