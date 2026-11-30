# videstate/schemas

The data type schemas of VideState: `boolean`, `integer`, `float`, `string`, `enum`, `optional`, `union`, `table`,
`record`, `color3`, `numberRange`, `numberSequence`, `colorSequence`, `udim`, `udim2`, and `vector2`.

Each builder returns a schema with `parse`, and a Vide source holding a valid value is accepted too. The schema core is part of this package, so it depends only on Vide. This package is being
split out of `videstate`. See the VideState documentation for the API.
