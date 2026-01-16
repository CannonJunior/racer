import 'package:vector_math/vector_math.dart';
import 'dart:typed_data';

/// Mesh - 3D geometry data structure for WebGL rendering
///
/// Contains vertices, indices, normals, and colors.
class Mesh {
  /// Vertex positions (x, y, z) packed as [x1, y1, z1, x2, y2, z2, ...]
  final Float32List vertices;

  /// Triangle indices (3 per triangle)
  final Uint16List indices;

  /// Normals (x, y, z) for lighting - one per vertex
  final Float32List? normals;

  /// Vertex colors (r, g, b, a) - one per vertex
  final Float32List? colors;

  Mesh({
    required this.vertices,
    required this.indices,
    this.normals,
    this.colors,
  }) {
    assert(vertices.length % 3 == 0, 'Vertices must be multiple of 3 (x, y, z)');
    assert(indices.length % 3 == 0, 'Indices must be multiple of 3 (triangles)');
  }

  /// Get number of vertices
  int get vertexCount => vertices.length ~/ 3;

  /// Get number of triangles
  int get triangleCount => indices.length ~/ 3;

  /// Create a plane mesh (ground plane)
  factory Mesh.plane({
    double width = 1.0,
    double height = 1.0,
    Vector3? color,
  }) {
    final halfW = width / 2;
    final halfH = height / 2;

    final vertices = Float32List.fromList([
      -halfW, 0, -halfH,
       halfW, 0, -halfH,
       halfW, 0,  halfH,
      -halfW, 0,  halfH,
      // Bottom face
      -halfW, 0, -halfH,
       halfW, 0, -halfH,
       halfW, 0,  halfH,
      -halfW, 0,  halfH,
    ]);

    final indices = Uint16List.fromList([
      0, 1, 2,  0, 2, 3,
      4, 6, 5,  4, 7, 6,
    ]);

    final normals = Float32List.fromList([
      0, 1, 0,  0, 1, 0,  0, 1, 0,  0, 1, 0,
      0, -1, 0,  0, -1, 0,  0, -1, 0,  0, -1, 0,
    ]);

    Float32List? colors;
    if (color != null) {
      colors = Float32List(8 * 4);
      for (int i = 0; i < 8; i++) {
        colors[i * 4 + 0] = color.x;
        colors[i * 4 + 1] = color.y;
        colors[i * 4 + 2] = color.z;
        colors[i * 4 + 3] = 1.0;
      }
    }

    return Mesh(
      vertices: vertices,
      indices: indices,
      normals: normals,
      colors: colors,
    );
  }

  /// Create a cube mesh
  factory Mesh.cube({
    double size = 1.0,
    Vector3? color,
  }) {
    final s = size / 2;

    final vertices = Float32List.fromList([
      // Front face (Z+)
      -s, -s,  s,   s, -s,  s,   s,  s,  s,  -s,  s,  s,
      // Back face (Z-)
      -s, -s, -s,   s, -s, -s,   s,  s, -s,  -s,  s, -s,
    ]);

    final indices = Uint16List.fromList([
      // Front
      0, 1, 2,  0, 2, 3,
      // Back
      5, 4, 7,  5, 7, 6,
      // Top
      3, 2, 6,  3, 6, 7,
      // Bottom
      4, 5, 1,  4, 1, 0,
      // Right
      1, 5, 6,  1, 6, 2,
      // Left
      4, 0, 3,  4, 3, 7,
    ]);

    final normals = Float32List.fromList([
      0, 0, 1,  0, 0, 1,  0, 0, 1,  0, 0, 1,
      0, 0, -1,  0, 0, -1,  0, 0, -1,  0, 0, -1,
    ]);

    Float32List? colors;
    if (color != null) {
      colors = Float32List(8 * 4);
      for (int i = 0; i < 8; i++) {
        colors[i * 4 + 0] = color.x;
        colors[i * 4 + 1] = color.y;
        colors[i * 4 + 2] = color.z;
        colors[i * 4 + 3] = 1.0;
      }
    }

    return Mesh(
      vertices: vertices,
      indices: indices,
      normals: normals,
      colors: colors,
    );
  }

  /// Create a race-car/fighter-jet hybrid aircraft mesh
  /// Combines sleek fuselage with delta wings and afterburner
  factory Mesh.aircraft({
    double length = 4.0,
    Vector3? primaryColor,
    Vector3? secondaryColor,
  }) {
    final primary = primaryColor ?? Vector3(0.8, 0.2, 0.1); // Red
    final secondary = secondaryColor ?? Vector3(0.2, 0.2, 0.2); // Dark gray

    // Aircraft proportions
    final halfLength = length / 2;
    final bodyWidth = length * 0.15;
    final bodyHeight = length * 0.12;
    final wingSpan = length * 0.8;
    final tailHeight = length * 0.2;

    // Build vertices for different components
    final List<double> verts = [];
    final List<int> inds = [];
    final List<double> norms = [];
    final List<double> cols = [];

    int vertexOffset = 0;

    // Helper to add a component
    void addComponent(List<double> componentVerts, List<int> componentInds,
        List<double> componentNorms, Vector3 color) {
      final numVerts = componentVerts.length ~/ 3;

      verts.addAll(componentVerts);
      norms.addAll(componentNorms);

      for (int i = 0; i < numVerts; i++) {
        cols.addAll([color.x, color.y, color.z, 1.0]);
      }

      for (final idx in componentInds) {
        inds.add(idx + vertexOffset);
      }

      vertexOffset += numVerts;
    }

    // FUSELAGE (elongated hexagonal prism tapering to nose)
    // Front nose cone
    addComponent([
      // Nose tip
      0, 0, -halfLength,
      // Front ring
      -bodyWidth * 0.3, -bodyHeight * 0.3, -halfLength * 0.7,
       bodyWidth * 0.3, -bodyHeight * 0.3, -halfLength * 0.7,
       bodyWidth * 0.5, 0, -halfLength * 0.7,
       bodyWidth * 0.3,  bodyHeight * 0.3, -halfLength * 0.7,
      -bodyWidth * 0.3,  bodyHeight * 0.3, -halfLength * 0.7,
      -bodyWidth * 0.5, 0, -halfLength * 0.7,
    ], [
      // Nose triangles
      0, 2, 1,  0, 3, 2,  0, 4, 3,  0, 5, 4,  0, 6, 5,  0, 1, 6,
    ], [
      0, 0, -1,
      -0.5, -0.5, -0.7,
       0.5, -0.5, -0.7,
       0.7, 0, -0.7,
       0.5,  0.5, -0.7,
      -0.5,  0.5, -0.7,
      -0.7, 0, -0.7,
    ], primary);

    // Main body section
    addComponent([
      // Front ring (at nose end of body)
      -bodyWidth * 0.5, -bodyHeight * 0.5, -halfLength * 0.5,
       bodyWidth * 0.5, -bodyHeight * 0.5, -halfLength * 0.5,
       bodyWidth * 0.7, 0, -halfLength * 0.5,
       bodyWidth * 0.5,  bodyHeight * 0.5, -halfLength * 0.5,
      -bodyWidth * 0.5,  bodyHeight * 0.5, -halfLength * 0.5,
      -bodyWidth * 0.7, 0, -halfLength * 0.5,
      // Rear ring (at tail end of body)
      -bodyWidth * 0.5, -bodyHeight * 0.5, halfLength * 0.6,
       bodyWidth * 0.5, -bodyHeight * 0.5, halfLength * 0.6,
       bodyWidth * 0.7, 0, halfLength * 0.6,
       bodyWidth * 0.5,  bodyHeight * 0.5, halfLength * 0.6,
      -bodyWidth * 0.5,  bodyHeight * 0.5, halfLength * 0.6,
      -bodyWidth * 0.7, 0, halfLength * 0.6,
    ], [
      // Body quads (as triangles)
      0, 1, 7,  0, 7, 6,   // bottom
      1, 2, 8,  1, 8, 7,   // bottom-right
      2, 3, 9,  2, 9, 8,   // right
      3, 4, 10, 3, 10, 9,  // top-right
      4, 5, 11, 4, 11, 10, // top
      5, 0, 6,  5, 6, 11,  // left
    ], [
      // Front ring normals
      -0.5, -0.5, 0,
       0.5, -0.5, 0,
       1, 0, 0,
       0.5,  0.5, 0,
      -0.5,  0.5, 0,
      -1, 0, 0,
      // Rear ring normals
      -0.5, -0.5, 0,
       0.5, -0.5, 0,
       1, 0, 0,
       0.5,  0.5, 0,
      -0.5,  0.5, 0,
      -1, 0, 0,
    ], primary);

    // DELTA WINGS (swept back like a fighter jet)
    addComponent([
      // Left wing - top face
      -bodyWidth * 0.7, 0, -halfLength * 0.2,        // root front
      -bodyWidth * 0.7, 0, halfLength * 0.5,         // root rear
      -wingSpan / 2, 0, halfLength * 0.3,            // tip
      // Left wing - bottom face
      -bodyWidth * 0.7, -0.02, -halfLength * 0.2,
      -bodyWidth * 0.7, -0.02, halfLength * 0.5,
      -wingSpan / 2, -0.02, halfLength * 0.3,
    ], [
      // Top face
      0, 1, 2,
      // Bottom face
      3, 5, 4,
    ], [
      0, 1, 0,  0, 1, 0,  0, 1, 0,
      0, -1, 0,  0, -1, 0,  0, -1, 0,
    ], secondary);

    addComponent([
      // Right wing - top face
      bodyWidth * 0.7, 0, -halfLength * 0.2,
      bodyWidth * 0.7, 0, halfLength * 0.5,
      wingSpan / 2, 0, halfLength * 0.3,
      // Right wing - bottom face
      bodyWidth * 0.7, -0.02, -halfLength * 0.2,
      bodyWidth * 0.7, -0.02, halfLength * 0.5,
      wingSpan / 2, -0.02, halfLength * 0.3,
    ], [
      0, 2, 1,
      3, 4, 5,
    ], [
      0, 1, 0,  0, 1, 0,  0, 1, 0,
      0, -1, 0,  0, -1, 0,  0, -1, 0,
    ], secondary);

    // VERTICAL TAIL (stabilizer)
    addComponent([
      0, bodyHeight * 0.5, halfLength * 0.4,        // base front
      0, bodyHeight * 0.5, halfLength * 0.8,        // base rear
      0, bodyHeight * 0.5 + tailHeight, halfLength * 0.7, // tip
    ], [
      0, 1, 2,
    ], [
      1, 0, 0,  1, 0, 0,  1, 0, 0,
    ], secondary);

    // REAR ENGINE/AFTERBURNER section
    addComponent([
      // Engine opening
      -bodyWidth * 0.4, -bodyHeight * 0.3, halfLength * 0.8,
       bodyWidth * 0.4, -bodyHeight * 0.3, halfLength * 0.8,
       bodyWidth * 0.4,  bodyHeight * 0.3, halfLength * 0.8,
      -bodyWidth * 0.4,  bodyHeight * 0.3, halfLength * 0.8,
      // Engine tip
      0, 0, halfLength,
    ], [
      0, 1, 4,  1, 2, 4,  2, 3, 4,  3, 0, 4,
    ], [
      -0.5, -0.5, 0.7,
       0.5, -0.5, 0.7,
       0.5,  0.5, 0.7,
      -0.5,  0.5, 0.7,
      0, 0, 1,
    ], Vector3(0.1, 0.1, 0.15)); // Dark engine

    // COCKPIT (glass canopy)
    addComponent([
      // Canopy base
      -bodyWidth * 0.3, bodyHeight * 0.4, -halfLength * 0.4,
       bodyWidth * 0.3, bodyHeight * 0.4, -halfLength * 0.4,
       bodyWidth * 0.25, bodyHeight * 0.4, -halfLength * 0.1,
      -bodyWidth * 0.25, bodyHeight * 0.4, -halfLength * 0.1,
      // Canopy top
      0, bodyHeight * 0.7, -halfLength * 0.25,
    ], [
      0, 1, 4,  1, 2, 4,  2, 3, 4,  3, 0, 4,
      0, 3, 2,  0, 2, 1, // base
    ], [
      -0.5, 0.7, -0.5,
       0.5, 0.7, -0.5,
       0.5, 0.7, 0.5,
      -0.5, 0.7, 0.5,
      0, 1, 0,
    ], Vector3(0.3, 0.5, 0.8)); // Blue-tinted glass

    return Mesh(
      vertices: Float32List.fromList(verts),
      indices: Uint16List.fromList(inds),
      normals: Float32List.fromList(norms),
      colors: Float32List.fromList(cols),
    );
  }

  /// Compute normals from vertices and indices
  static Float32List computeNormals(Float32List vertices, Uint16List indices) {
    final normals = Float32List(vertices.length);

    for (int i = 0; i < indices.length; i += 3) {
      final i0 = indices[i] * 3;
      final i1 = indices[i + 1] * 3;
      final i2 = indices[i + 2] * 3;

      final v0 = Vector3(vertices[i0], vertices[i0 + 1], vertices[i0 + 2]);
      final v1 = Vector3(vertices[i1], vertices[i1 + 1], vertices[i1 + 2]);
      final v2 = Vector3(vertices[i2], vertices[i2 + 1], vertices[i2 + 2]);

      final edge1 = v1 - v0;
      final edge2 = v2 - v0;
      final normal = edge1.cross(edge2).normalized();

      for (final idx in [i0, i1, i2]) {
        normals[idx] += normal.x;
        normals[idx + 1] += normal.y;
        normals[idx + 2] += normal.z;
      }
    }

    for (int i = 0; i < normals.length; i += 3) {
      final normal = Vector3(normals[i], normals[i + 1], normals[i + 2]).normalized();
      normals[i] = normal.x;
      normals[i + 1] = normal.y;
      normals[i + 2] = normal.z;
    }

    return normals;
  }

  @override
  String toString() {
    return 'Mesh(vertices: $vertexCount, triangles: $triangleCount)';
  }
}
