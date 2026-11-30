require "test_helper"

class PokernowImportsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @game = games(:one)
    @club = @game.club
    @game.player_sessions.destroy_all
    post session_url, params: { email_address: users(:one).email_address, password: "password" }
  end

  test "shows the import page" do
    get new_club_game_pokernow_import_url(@club, @game)
    assert_response :success
  end

  test "imports uploaded files" do
    post club_game_pokernow_import_url(@club, @game), params: {
      ledger: fixture_file_upload("pokernow_ledger.csv", "text/csv"),
      log: fixture_file_upload("pokernow_log.csv", "text/csv"),
      chips_per_unit: "1",
      mapping: { "tsIuLJib3K" => "new", "j-teXfU_4P" => "new", "c3Xy-1" => "skip" }
    }

    assert_redirected_to club_game_url(@club, @game)
    assert_equal %w[hud-test villain], @game.reload.player_sessions.map { |s| s.player.name }.sort
    assert_includes @game.reload.game_log.content, "♣"
  end

  test "sends errors back to the import page" do
    post club_game_pokernow_import_url(@club, @game), params: { chips_per_unit: "1" }
    assert_redirected_to new_club_game_pokernow_import_url(@club, @game)
  end

  test "requires a signed in user" do
    delete session_url
    get new_club_game_pokernow_import_url(@club, @game)
    assert_redirected_to new_session_url
  end
end
