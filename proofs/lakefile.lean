import Lake
open Lake DSL

package «omega-resir-proofs» where
  -- Standalone pure Lean 4 Core/Init verification oracle for omega-resir.
  -- Zero external dependencies, zero network calls, zero runtime footprint.

@[default_target]
lean_lib «OmegaResirProofs» where
  roots := #[`PhysicsContract, `AegisCap, `ReversibleLive, `ContainersMesh, `OmxTernary, `ResidentMathPhys, `All]
