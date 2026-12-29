defmodule SchemaWeb.SchemaControllerTest do
  use SchemaWeb.ConnCase, async: true

  test "GET /api/version reports the loaded schema version", %{conn: conn} do
    assert conn |> get("/api/version") |> json_response(200) == %{"version" => "1.0.0-test"}
  end

  test "GET /api/classes/authentication exposes the public class definition", %{conn: conn} do
    class = conn |> get("/api/classes/authentication") |> json_response(200)

    assert class["uid"] == 3002
    assert class["attributes"]["user"]["object_type"] == "user"
    refute Map.has_key?(class["attributes"]["user"], "_source")
  end

  test "GET /api/objects/user exposes the referenced object", %{conn: conn} do
    user = conn |> get("/api/objects/user") |> json_response(200)

    assert user["name"] == "user"
    assert user["attributes"]["name"]["type"] == "string_t"
    refute Map.has_key?(user, "_links")
  end

  test "unknown classes and objects return JSON errors", %{conn: conn} do
    for path <- ["/api/classes/missing", "/api/objects/missing"] do
      assert %{"error" => error} = conn |> get(path) |> json_response(404)
      assert error =~ "missing"
    end
  end

  describe "GET /schema/classes/authentication" do
    test "omitting profiles includes all profile attributes", %{conn: conn} do
      schema = conn |> get("/schema/classes/authentication?extensions=") |> json_response(200)

      assert_fields(schema, ~w(api cloud message osint user), ~w(cloud osint user))
    end

    test "an empty profiles value includes only core attributes", %{conn: conn} do
      schema =
        conn |> get("/schema/classes/authentication?extensions=&profiles=") |> json_response(200)

      assert_fields(schema, ~w(message user), ~w(user))
      assert schema["properties"]["user"]["$ref"] == "#/$defs/user"
      assert schema["$defs"]["user"]["properties"]["name"]["type"] == "string"
    end

    test "selecting Cloud includes core and Cloud attributes", %{conn: conn} do
      schema =
        conn
        |> get("/schema/classes/authentication?extensions=&profiles=cloud")
        |> json_response(200)

      assert_fields(schema, ~w(api cloud message user), ~w(cloud user))
    end
  end

  defp assert_fields(schema, properties, required) do
    assert Enum.sort(Map.keys(schema["properties"])) == properties
    assert Enum.sort(schema["required"]) == required
  end
end
