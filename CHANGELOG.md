# Changelog

## 1.0.0

Keep interval sampling and dimension queries local to PatternFolds.
See the migration examples below for the methods removed in 0.3.

## 0.3.0

**Breaking change.** This package no longer adds sampling and dimension
methods to the external Interval type. To sample one floating-point
interval `i`, use `rand(IntervalsFold(i, 0.0, 1))`. Correct indexing and
iteration and guard against aliasing during unfolding.
