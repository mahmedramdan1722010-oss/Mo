import { useMemo, useRef } from 'react';
import { Canvas, useFrame } from '@react-three/fiber';
import * as THREE from 'three';
import type { HamoState } from '../components/hamoTypes';

const STATE_COLOR: Record<HamoState, string> = {
  idle: '#ff4d5a',
  listening: '#7bd7ff',
  thinking: '#ffb020',
  speaking: '#ff737d',
  error: '#ff2638',
  offline: '#6b6b74',
};

function Robot({ state }: { state: HamoState }) {
  const grp = useRef<THREE.Group>(null);
  const eyeL = useRef<THREE.Mesh>(null);
  const eyeR = useRef<THREE.Mesh>(null);
  const ring = useRef<THREE.Mesh>(null);

  const eyeMat = useMemo(
    () => new THREE.MeshBasicMaterial({ color: new THREE.Color(STATE_COLOR[state]) }),
    [state]
  );
  const bodyMat = useMemo(
    () =>
      new THREE.MeshPhysicalMaterial({
        color: new THREE.Color('#141417'),
        metalness: 0.55,
        roughness: 0.22,
        clearcoat: 1,
        clearcoatRoughness: 0.15,
      }),
    []
  );
  const glassMat = useMemo(
    () =>
      new THREE.MeshPhysicalMaterial({
        color: new THREE.Color('#2a2a30'),
        metalness: 0.1,
        roughness: 0.08,
        transparent: true,
        opacity: 0.55,
        clearcoat: 1,
      }),
    []
  );
  const ringMat = useMemo(
    () => new THREE.MeshBasicMaterial({ color: new THREE.Color(STATE_COLOR[state]), transparent: true, opacity: 0.85 }),
    [state]
  );

  useFrame((s, delta) => {
    const t = s.clock.elapsedTime;
    if (grp.current) {
      grp.current.position.y = Math.sin(t * 1.6) * 0.06;
      grp.current.rotation.y = Math.sin(t * 0.6) * 0.35;
      grp.current.rotation.z = Math.sin(t * 1.1) * 0.04;
    }
    const blink = state === 'offline' ? 0.15 : Math.abs(Math.sin(t * (state === 'thinking' ? 6 : 1.4))) > 0.96 ? 0.2 : 1;
    const talk = state === 'speaking' ? 1 + Math.sin(t * 18) * 0.35 : 1;
    [eyeL, eyeR].forEach((r) => {
      if (r.current) r.current.scale.set(1, blink * talk, 1);
    });
    if (ring.current) {
      ring.current.rotation.z += delta * (state === 'thinking' ? 3.2 : 1.1);
      ring.current.rotation.x = Math.PI / 2 + Math.sin(t) * 0.2;
    }
  });

  return (
    <group ref={grp} position={[0, 0, 0]}>
      {/* head */}
      <mesh material={bodyMat}>
        <sphereGeometry args={[0.62, 40, 40]} />
      </mesh>
      {/* glass visor */}
      <mesh material={glassMat} position={[0, 0.02, 0.42]} scale={[0.86, 0.5, 0.42]}>
        <sphereGeometry args={[0.62, 32, 32]} />
      </mesh>
      {/* eyes */}
      <mesh ref={eyeL} material={eyeMat} position={[-0.2, 0.06, 0.56]}>
        <sphereGeometry args={[0.085, 20, 20]} />
      </mesh>
      <mesh ref={eyeR} material={eyeMat} position={[0.2, 0.06, 0.56]}>
        <sphereGeometry args={[0.085, 20, 20]} />
      </mesh>
      {/* antenna */}
      <mesh material={bodyMat} position={[0, 0.66, 0]}>
        <cylinderGeometry args={[0.02, 0.03, 0.24, 10]} />
      </mesh>
      <mesh material={eyeMat} position={[0, 0.8, 0]}>
        <sphereGeometry args={[0.06, 14, 14]} />
      </mesh>
      {/* orbit ring */}
      <mesh ref={ring} material={ringMat}>
        <torusGeometry args={[0.86, 0.016, 10, 60]} />
      </mesh>
    </group>
  );
}

export default function HamoRobot({ state }: { state: HamoState }) {
  return (
    <Canvas dpr={[1, 1.75]} camera={{ position: [0, 0.1, 2.2], fov: 40 }} gl={{ alpha: true, antialias: true }}>
      <ambientLight intensity={0.7} />
      <directionalLight position={[2, 3, 4]} intensity={1.4} />
      <pointLight position={[-2, -1, 2]} intensity={6} color="#ff4d5a" />
      <Robot state={state} />
    </Canvas>
  );
}
