defmodule Schema.GeneratorTest do
  use ExUnit.Case, async: true

  alias Schema.Generator

  @integer %{type: "integer_t", requirement: "required"}
  @deprecated_field Map.put(@integer, :"@deprecated", %{since: "1.7.0"})

  test "sample events omit deprecated attributes, including an enum's sibling" do
    class = %{
      name: "example",
      attributes: %{
        legacy: @deprecated_field,
        status: @deprecated_field,
        status_id: Map.merge(@integer, %{enum: %{"1": %{caption: "Ready"}}, sibling: "status"})
      }
    }

    assert Generator.generate_sample_event(class, nil) == %{status_id: 1}
  end

  test "an at_least_one constraint cannot restore a deprecated field" do
    object = %{
      name: "example",
      attributes: %{legacy: @deprecated_field, current: %{@integer | requirement: "optional"}},
      constraints: %{at_least_one: ["legacy", "current"]}
    }

    for _ <- 1..16 do
      assert %{current: value} = sample = Generator.generate_sample_object(object, nil)
      assert is_integer(value)
      refute Map.has_key?(sample, :legacy)
    end

    object = put_in(object.constraints.at_least_one, ["legacy"])
    refute Map.has_key?(Generator.generate_sample_object(object, nil), :legacy)
  end

  test "attack samples use the tactic field available in each schema version" do
    shared = %{technique: %{}, version: %{}}
    modern = Map.merge(shared, %{tactic: %{}, tactics: @deprecated_field})
    legacy = Map.put(shared, :tactics, %{})

    modern_sample = Generator.generate_sample_object(%{name: "attack", attributes: modern}, nil)
    assert %{tactic: %{uid: "TA" <> _, name: _}, technique: %{uid: "T" <> _}} = modern_sample
    refute Map.has_key?(modern_sample, :tactics)

    legacy_sample = Generator.generate_sample_object(%{name: "attack", attributes: legacy}, nil)
    assert [%{uid: "TA" <> _, name: _} | _] = legacy_sample.tactics
    refute Map.has_key?(legacy_sample, :tactic)
  end

  test "a constrained replacement retains its array type" do
    object = %{
      name: "example",
      attributes: %{
        legacy: @deprecated_field,
        values: %{type: "boolean_t", is_array: true, requirement: "optional"}
      },
      constraints: %{at_least_one: ["legacy", "values"]}
    }

    :rand.seed(:exsss, {3, 7, 11})

    for _ <- 1..16 do
      assert %{values: [_ | _] = values} = sample = Generator.generate_sample_object(object, nil)
      assert Enum.all?(values, &is_boolean/1)
      refute Map.has_key?(sample, :legacy)
    end
  end

  test "location samples preserve longitude and latitude on either side of the schema change" do
    modern = %{
      name: "location",
      attributes: %{lat: %{}, long: %{}, coordinates: @deprecated_field}
    }

    legacy = %{name: "location", attributes: %{coordinates: %{}}}

    assert %{long: long, lat: lat} = sample = Generator.generate_sample_object(modern, nil)
    assert long >= -180 and long <= 180
    assert lat >= -90 and lat <= 90
    refute Map.has_key?(sample, :coordinates)

    assert %{coordinates: [long, lat]} = sample = Generator.generate_sample_object(legacy, nil)
    assert long >= -180 and long <= 180
    assert lat >= -90 and lat <= 90
    refute Map.has_key?(sample, :lat)
    refute Map.has_key?(sample, :long)
  end
end
