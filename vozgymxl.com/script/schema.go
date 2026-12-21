// Package dbsql embebe los scripts SQL que usa el API.
package dbsql

import _ "embed"

//go:embed script_sqllite.sql
var SQLiteSchema string
