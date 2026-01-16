import 'dart:html' as html;
import 'package:vector_math/vector_math.dart';
import 'camera3d.dart';
import 'mesh.dart';
import 'math/transform3d.dart';
import 'shader_program.dart';

/// WebGLRenderer - Core 3D rendering engine for aircraft racing
///
/// Manages WebGL context, shader programs, buffers, and rendering pipeline.
class WebGLRenderer {
  final html.CanvasElement canvas;
  final dynamic gl;

  /// Active shader program
  late ShaderProgram shader;
  ShaderProgram? terrainShader;
  ShaderProgram? effectShader;

  /// Lighting parameters
  Vector3 lightPosition = Vector3(50, 100, 50);
  Vector3 lightColor = Vector3(1.0, 1.0, 0.95);
  Vector3 ambientColor = Vector3(0.4, 0.4, 0.5);

  /// Fog parameters
  Vector3 fogColor = Vector3(0.1, 0.1, 0.15);
  double fogDensity = 0.002;

  /// Cached buffers for meshes
  final Map<Mesh, _MeshBuffers> _meshBuffers = {};

  // GUARDRAIL: Maximum number of cached mesh buffers to prevent VRAM exhaustion
  static const int _maxCachedBuffers = 100;

  // GUARDRAIL: Track buffer count for monitoring
  int get cachedBufferCount => _meshBuffers.length;

  /// Sky gradient colors
  final Vector3 skyTop = Vector3(0.05, 0.05, 0.15);
  final Vector3 skyHorizon = Vector3(0.2, 0.1, 0.3);

  WebGLRenderer._(this.canvas, this.gl) {
    _initialize();
  }

  /// Create a WebGLRenderer from a canvas element
  factory WebGLRenderer(html.CanvasElement canvas) {
    final gl = canvas.getContext3d(
      alpha: false,
      depth: true,
      antialias: true,
    );

    if (gl == null) {
      throw Exception('WebGL not supported');
    }

    return WebGLRenderer._(canvas, gl);
  }

  /// Initialize WebGL state
  void _initialize() {
    // Enable depth testing
    gl.enable(0x0B71); // DEPTH_TEST
    gl.depthFunc(0x0201); // LESS

    // Enable backface culling
    gl.enable(0x0B44); // CULL_FACE
    gl.cullFace(0x0405); // BACK

    // Enable alpha blending
    gl.enable(0x0BE2); // BLEND
    gl.blendFunc(0x0302, 0x0303); // SRC_ALPHA, ONE_MINUS_SRC_ALPHA

    // Set clear color (dark space-like background)
    gl.clearColor(fogColor.x, fogColor.y, fogColor.z, 1.0);

    // Create shaders
    shader = ShaderProgram.fromSource(gl, defaultVertexShader, defaultFragmentShader);
    terrainShader = ShaderProgram.fromSource(gl, terrainVertexShader, terrainFragmentShader);
    effectShader = ShaderProgram.fromSource(gl, speedEffectVertexShader, speedEffectFragmentShader);

    print('WebGLRenderer initialized for aircraft racing');
  }

  /// Clear the screen
  void clear() {
    gl.clear(0x00004000 | 0x00000100); // COLOR_BUFFER_BIT | DEPTH_BUFFER_BIT
  }

  /// Render a mesh with given transform and camera
  void render(Mesh mesh, Transform3d transform, Camera3D camera) {
    final buffers = _getOrCreateBuffers(mesh);

    shader.use();

    // Set matrices
    shader.setUniformMatrix4('uProjection', camera.getProjectionMatrix());
    shader.setUniformMatrix4('uView', camera.getViewMatrix());
    shader.setUniformMatrix4('uModel', transform.toMatrix());

    // Set lighting uniforms
    shader.setUniformVector3('uLightPos', lightPosition);
    shader.setUniformVector3('uLightColor', lightColor);
    shader.setUniformVector3('uAmbientColor', ambientColor);

    _bindAndDraw(buffers, mesh);
  }

  /// Render terrain with fog effect
  void renderTerrain(Mesh mesh, Transform3d transform, Camera3D camera) {
    final buffers = _getOrCreateBuffers(mesh);

    terrainShader!.use();

    terrainShader!.setUniformMatrix4('uProjection', camera.getProjectionMatrix());
    terrainShader!.setUniformMatrix4('uView', camera.getViewMatrix());
    terrainShader!.setUniformMatrix4('uModel', transform.toMatrix());
    terrainShader!.setUniformFloat('uFogDensity', fogDensity);
    terrainShader!.setUniformVector3('uFogColor', fogColor);

    _bindAndDrawSimple(buffers, mesh, terrainShader!);
  }

  /// Render speed effect (afterburner, trails, etc.)
  void renderEffect(Mesh mesh, Transform3d transform, Camera3D camera, double intensity) {
    final buffers = _getOrCreateBuffers(mesh);

    effectShader!.use();

    effectShader!.setUniformMatrix4('uProjection', camera.getProjectionMatrix());
    effectShader!.setUniformMatrix4('uView', camera.getViewMatrix());
    effectShader!.setUniformMatrix4('uModel', transform.toMatrix());
    effectShader!.setUniformFloat('uIntensity', intensity.clamp(0.0, 1.0));

    _bindAndDrawSimple(buffers, mesh, effectShader!);
  }

  /// Bind buffers and draw mesh with full shader
  void _bindAndDraw(_MeshBuffers buffers, Mesh mesh) {
    // Position attribute
    final positionLoc = shader.getAttribLocation('aPosition');
    if (positionLoc >= 0) {
      gl.bindBuffer(0x8892, buffers.vertexBuffer);
      gl.enableVertexAttribArray(positionLoc);
      gl.vertexAttribPointer(positionLoc, 3, 0x1406, false, 0, 0);
    }

    // Normal attribute
    final normalLoc = shader.getAttribLocation('aNormal');
    if (normalLoc >= 0 && buffers.normalBuffer != null) {
      gl.bindBuffer(0x8892, buffers.normalBuffer);
      gl.enableVertexAttribArray(normalLoc);
      gl.vertexAttribPointer(normalLoc, 3, 0x1406, false, 0, 0);
    }

    // Color attribute
    final colorLoc = shader.getAttribLocation('aColor');
    if (colorLoc >= 0) {
      if (buffers.colorBuffer != null) {
        gl.bindBuffer(0x8892, buffers.colorBuffer);
        gl.enableVertexAttribArray(colorLoc);
        gl.vertexAttribPointer(colorLoc, 4, 0x1406, false, 0, 0);
      } else {
        gl.disableVertexAttribArray(colorLoc);
        gl.vertexAttrib4f(colorLoc, 1.0, 1.0, 1.0, 1.0);
      }
    }

    // Draw
    gl.bindBuffer(0x8893, buffers.indexBuffer);
    gl.drawElements(0x0004, mesh.indices.length, 0x1403, 0);

    // Cleanup
    if (positionLoc >= 0) gl.disableVertexAttribArray(positionLoc);
    if (normalLoc >= 0) gl.disableVertexAttribArray(normalLoc);
    if (colorLoc >= 0) gl.disableVertexAttribArray(colorLoc);
  }

  /// Bind buffers and draw with simple shader (no normals)
  void _bindAndDrawSimple(_MeshBuffers buffers, Mesh mesh, ShaderProgram shaderProg) {
    final positionLoc = shaderProg.getAttribLocation('aPosition');
    if (positionLoc >= 0) {
      gl.bindBuffer(0x8892, buffers.vertexBuffer);
      gl.enableVertexAttribArray(positionLoc);
      gl.vertexAttribPointer(positionLoc, 3, 0x1406, false, 0, 0);
    }

    final colorLoc = shaderProg.getAttribLocation('aColor');
    if (colorLoc >= 0) {
      if (buffers.colorBuffer != null) {
        gl.bindBuffer(0x8892, buffers.colorBuffer);
        gl.enableVertexAttribArray(colorLoc);
        gl.vertexAttribPointer(colorLoc, 4, 0x1406, false, 0, 0);
      } else {
        gl.disableVertexAttribArray(colorLoc);
        gl.vertexAttrib4f(colorLoc, 1.0, 1.0, 1.0, 1.0);
      }
    }

    gl.bindBuffer(0x8893, buffers.indexBuffer);
    gl.drawElements(0x0004, mesh.indices.length, 0x1403, 0);

    if (positionLoc >= 0) gl.disableVertexAttribArray(positionLoc);
    if (colorLoc >= 0) gl.disableVertexAttribArray(colorLoc);
  }

  /// Get or create GPU buffers for a mesh
  _MeshBuffers _getOrCreateBuffers(Mesh mesh) {
    if (_meshBuffers.containsKey(mesh)) {
      return _meshBuffers[mesh]!;
    }

    // GUARDRAIL: Enforce buffer cache limit to prevent VRAM exhaustion
    if (_meshBuffers.length >= _maxCachedBuffers) {
      print('WARNING: Buffer cache limit reached ($_maxCachedBuffers), cleaning oldest entries');
      _cleanupOldestBuffers(_maxCachedBuffers ~/ 4); // Remove 25% of oldest
    }

    final buffers = _MeshBuffers(
      vertexBuffer: _createBuffer(0x8892, mesh.vertices),
      indexBuffer: _createBuffer(0x8893, mesh.indices),
      normalBuffer: mesh.normals != null
          ? _createBuffer(0x8892, mesh.normals!)
          : null,
      colorBuffer: mesh.colors != null
          ? _createBuffer(0x8892, mesh.colors!)
          : null,
    );

    _meshBuffers[mesh] = buffers;
    return buffers;
  }

  /// GUARDRAIL: Remove oldest buffer entries to free VRAM
  void _cleanupOldestBuffers(int count) {
    if (count <= 0 || _meshBuffers.isEmpty) return;

    // Get the first 'count' entries (oldest, assuming insertion order)
    final entriesToRemove = _meshBuffers.entries.take(count).toList();

    for (final entry in entriesToRemove) {
      _deleteBuffers(entry.value);
      _meshBuffers.remove(entry.key);
    }

    print('Cleaned up $count buffer entries, ${_meshBuffers.length} remaining');
  }

  /// GUARDRAIL: Manually remove buffers for a specific mesh
  void removeMeshBuffers(Mesh mesh) {
    final buffers = _meshBuffers.remove(mesh);
    if (buffers != null) {
      _deleteBuffers(buffers);
    }
  }

  /// Helper to delete GPU buffers
  void _deleteBuffers(_MeshBuffers buffers) {
    gl.deleteBuffer(buffers.vertexBuffer);
    gl.deleteBuffer(buffers.indexBuffer);
    if (buffers.normalBuffer != null) gl.deleteBuffer(buffers.normalBuffer);
    if (buffers.colorBuffer != null) gl.deleteBuffer(buffers.colorBuffer);
  }

  /// Create a WebGL buffer and upload data
  dynamic _createBuffer(int target, dynamic data) {
    final buffer = gl.createBuffer();
    if (buffer == null) {
      throw Exception('Failed to create WebGL buffer');
    }

    gl.bindBuffer(target, buffer);
    gl.bufferData(target, data, 0x88E4); // STATIC_DRAW
    gl.bindBuffer(target, null);

    return buffer;
  }

  /// Resize renderer
  void resize(int width, int height) {
    canvas.width = width;
    canvas.height = height;
    gl.viewport(0, 0, width, height);
  }

  /// Dispose all resources
  void dispose() {
    for (final buffers in _meshBuffers.values) {
      gl.deleteBuffer(buffers.vertexBuffer);
      gl.deleteBuffer(buffers.indexBuffer);
      if (buffers.normalBuffer != null) gl.deleteBuffer(buffers.normalBuffer);
      if (buffers.colorBuffer != null) gl.deleteBuffer(buffers.colorBuffer);
    }
    _meshBuffers.clear();

    shader.dispose();
    terrainShader?.dispose();
    effectShader?.dispose();

    print('WebGLRenderer disposed');
  }
}

/// Internal class to store GPU buffers for a mesh
class _MeshBuffers {
  final dynamic vertexBuffer;
  final dynamic indexBuffer;
  final dynamic normalBuffer;
  final dynamic colorBuffer;

  _MeshBuffers({
    required this.vertexBuffer,
    required this.indexBuffer,
    this.normalBuffer,
    this.colorBuffer,
  });
}
