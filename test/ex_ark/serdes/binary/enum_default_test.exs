defmodule ExArk.Serdes.Binary.Fields.EnumDefaultTest do
  @moduledoc """
  A value enum field that the caller leaves out is written with its default. This is what happens
  when an object stored before a group was added is read and then written with a newer registry.
  """
  use ExUnit.Case, async: true

  @registry JSON.encode!(%{
              enums: [
                %{
                  name: "SiteType",
                  object_namespace: "ex_ark::test",
                  enum_class: "uint8",
                  enum_type: "value",
                  values: %{Unknown: 0, Waypoints: 1, Columns: 2}
                },
                %{
                  name: "NoZero",
                  object_namespace: "ex_ark::test",
                  enum_class: "uint8",
                  enum_type: "value",
                  values: %{ONE: 1, TWO: 2}
                }
              ],
              schemas: [
                %{
                  name: "Zone",
                  object_namespace: "ex_ark::test",
                  fields: [%{name: "name", type: "string"}],
                  groups: [
                    %{
                      identifier: 0,
                      fields: [
                        %{name: "site_type", type: "enum", object_type: "ex_ark::test::SiteType"},
                        %{name: "site_ids", type: "arraylist", ctr_value_type: %{type: "guid"}}
                      ]
                    }
                  ]
                },
                %{
                  name: "NoZeroObject",
                  object_namespace: "ex_ark::test",
                  fields: [%{name: "field", type: "enum", object_type: "ex_ark::test::NoZero"}],
                  groups: []
                }
              ]
            })

  setup do
    {:ok, registry} = ExArk.Registry.build(@registry)
    %{registry: registry}
  end

  test "a missing enum field in a group is written as the name whose value is 0", %{registry: registry} do
    type = "ex_ark::test::Zone"

    {:ok, serialized} = ExArk.write_object_to_bytes(registry, type, %{name: "Dock 3"})
    {:ok, deserialized} = ExArk.read_object_from_bytes(registry, type, serialized)

    assert deserialized == %{name: "Dock 3", site_type: :Unknown, site_ids: []}
  end

  test "a given enum value is not replaced by the default", %{registry: registry} do
    type = "ex_ark::test::Zone"
    data = %{name: "Dock 3", site_type: :Columns, site_ids: ["0b0e4a52-6d0c-4d0b-9c33-0f6f6a3f7a01"]}

    {:ok, serialized} = ExArk.write_object_to_bytes(registry, type, data)

    assert {:ok, ^data} = ExArk.read_object_from_bytes(registry, type, serialized)
  end

  test "a missing enum field with no name for 0 is written as 0", %{registry: registry} do
    type = "ex_ark::test::NoZeroObject"

    {:ok, serialized} = ExArk.write_object_to_bytes(registry, type, %{})

    assert {:ok, %{field: nil}} = ExArk.read_object_from_bytes(registry, type, serialized)
  end
end
