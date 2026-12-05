using UnityEngine;

/// <summary>Places an animated, fractured magical surface behind a camera.</summary>
[DisallowMultipleComponent]
public sealed class MagicalShatteredBackground : MonoBehaviour
{
    const float BackgroundDistance = 100f;

    Camera targetCamera;
    Transform backgroundSurface;
    Material backgroundMaterial;

    void Awake()
    {
        targetCamera = GetComponent<Camera>();
        if (targetCamera == null) targetCamera = Camera.main;
        if (targetCamera == null) { enabled = false; return; }

        Shader shader = Shader.Find("Marcus/Dreamcore Particle Sky");
        if (shader == null) { enabled = false; return; }

        backgroundMaterial = new Material(shader) { name = "Dreamcore Particle Sky" };
        var surface = new GameObject("Dreamcore Background Surface");
        surface.layer = gameObject.layer;
        backgroundSurface = surface.transform;
        backgroundSurface.SetParent(targetCamera.transform, false);
        backgroundSurface.localPosition = Vector3.forward * Mathf.Min(BackgroundDistance, targetCamera.farClipPlane - 1f);

        var mesh = new Mesh { name = "Dreamcore Background Quad" };
        mesh.vertices = new[]
        {
            new Vector3(-0.5f, -0.5f, 0f), new Vector3(0.5f, -0.5f, 0f),
            new Vector3(-0.5f, 0.5f, 0f), new Vector3(0.5f, 0.5f, 0f)
        };
        mesh.uv = new[] { Vector2.zero, Vector2.right, Vector2.up, Vector2.one };
        mesh.triangles = new[] { 0, 2, 1, 2, 3, 1 };
        mesh.RecalculateBounds();
        surface.AddComponent<MeshFilter>().sharedMesh = mesh;
        surface.AddComponent<MeshRenderer>().sharedMaterial = backgroundMaterial;
    }

    void LateUpdate()
    {
        if (targetCamera == null || backgroundSurface == null) return;
        float distance = backgroundSurface.localPosition.z;
        float height = 2f * distance * Mathf.Tan(targetCamera.fieldOfView * 0.5f * Mathf.Deg2Rad);
        float aspect = Mathf.Max(0.1f, targetCamera.aspect);
        backgroundSurface.localScale = new Vector3(height * aspect, height, 1f);
        backgroundMaterial.SetFloat("_Aspect", aspect);
    }

    void OnDestroy()
    {
        if (backgroundSurface != null)
        {
            MeshFilter filter = backgroundSurface.GetComponent<MeshFilter>();
            if (filter != null && filter.sharedMesh != null) Destroy(filter.sharedMesh);
            Destroy(backgroundSurface.gameObject);
        }
        if (backgroundMaterial != null) Destroy(backgroundMaterial);
    }
}
