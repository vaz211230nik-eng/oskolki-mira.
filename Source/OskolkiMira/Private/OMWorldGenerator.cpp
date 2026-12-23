#include "OMWorldGenerator.h"
#include "Components/StaticMeshComponent.h"
#include "Components/DirectionalLightComponent.h"
#include "Components/SkyLightComponent.h"
#include "Components/ExponentialHeightFogComponent.h"
#include "Engine/DirectionalLight.h"
#include "Engine/SkyLight.h"
#include "UObject/ConstructorHelpers.h"
#include "Materials/MaterialInstanceDynamic.h"

AOMWorldGenerator::AOMWorldGenerator()
{
    PrimaryActorTick.bCanEverTick = false;
    SceneRoot = CreateDefaultSubobject<USceneComponent>(TEXT("WorldRoot"));
    SetRootComponent(SceneRoot);

    // Keep the generated greybox readable even when no hand-authored level exists.
    SunLight = CreateDefaultSubobject<UDirectionalLightComponent>(TEXT("SunLight"));
    SunLight->SetupAttachment(SceneRoot);
    SunLight->SetMobility(EComponentMobility::Movable);
    SunLight->SetIntensity(10.f);
    SunLight->SetLightColor(FLinearColor(1.0f, 0.88f, 0.70f));
    SunLight->SetRelativeRotation(FRotator(-48.f, -35.f, 0.f));

    AmbientLight = CreateDefaultSubobject<USkyLightComponent>(TEXT("AmbientLight"));
    AmbientLight->SetupAttachment(SceneRoot);
    AmbientLight->SetMobility(EComponentMobility::Movable);
    AmbientLight->SetIntensity(1.0f);
    AmbientLight->bRealTimeCapture = true;

    AtmosphereFog = CreateDefaultSubobject<UExponentialHeightFogComponent>(TEXT("AtmosphereFog"));
    AtmosphereFog->SetupAttachment(SceneRoot);
    AtmosphereFog->SetFogDensity(0.006f);
    AtmosphereFog->SetFogHeightFalloff(0.2f);
}

void AOMWorldGenerator::BeginPlay()
{
    Super::BeginPlay();
    // Broad water surface under the archipelago.
    AddPrimitive(TEXT("/Engine/BasicShapes/Cube.Cube"), FVector(0,0,-180), FVector(180,180,0.12f), FRotator::ZeroRotator, FLinearColor(0.025f,0.20f,0.28f));
    BuildIsland(FVector(0,0,0), 1.0f, 18, 19);
    BuildIsland(FVector(1900,900,-35), 0.48f, 8, 41);
    BuildIsland(FVector(-1750,1250,-55), 0.38f, 6, 73);
    BuildIsland(FVector(700,-1900,-70), 0.32f, 4, 97);
}

void AOMWorldGenerator::AddPrimitive(const TCHAR* MeshPath, const FVector& Location, const FVector& Scale, const FRotator& Rotation, const FLinearColor& Tint)
{
    UStaticMesh* Mesh = LoadObject<UStaticMesh>(nullptr, MeshPath);
    if (!Mesh) return;
    UStaticMeshComponent* Part = NewObject<UStaticMeshComponent>(this);
    Part->SetStaticMesh(Mesh);
    Part->SetupAttachment(SceneRoot);
    Part->SetRelativeLocation(Location);
    Part->SetRelativeScale3D(Scale);
    Part->SetRelativeRotation(Rotation);
    Part->SetCollisionProfileName(TEXT("BlockAll"));
    Part->RegisterComponent();
    UMaterialInstanceDynamic* Material = Part->CreateAndSetMaterialInstanceDynamic(0);
    if (Material)
    {
        Material->SetVectorParameterValue(TEXT("Color"), Tint);
        Material->SetVectorParameterValue(TEXT("BaseColor"), Tint);
    }
}

void AOMWorldGenerator::BuildIsland(const FVector& Center, float Radius, int32 TreeCount, int32 Seed)
{
    FRandomStream Random(Seed);
    const float S = 1050.f * Radius;
    AddPrimitive(TEXT("/Engine/BasicShapes/Cube.Cube"), Center + FVector(0,0,-75), FVector(S/100.f,S/100.f,1.4f), FRotator(0,Random.FRandRange(-8.f,8.f),0), FLinearColor(0.23f,0.37f,0.22f));
    AddPrimitive(TEXT("/Engine/BasicShapes/Cube.Cube"), Center + FVector(0,0,-155), FVector(S*0.92f/100.f,S*0.92f/100.f,1.3f), FRotator::ZeroRotator, FLinearColor(0.30f,0.27f,0.23f));

    for (int32 Index = 0; Index < TreeCount; ++Index)
    {
        const float X = Random.FRandRange(-S*0.78f, S*0.78f);
        const float Y = Random.FRandRange(-S*0.78f, S*0.78f);
        const FVector Tree = Center + FVector(X,Y,-5.f);
        AddPrimitive(TEXT("/Engine/BasicShapes/Cylinder.Cylinder"), Tree + FVector(0,0,105), FVector(0.20f,0.20f,1.05f), FRotator::ZeroRotator, FLinearColor(0.25f,0.13f,0.07f));
        AddPrimitive(TEXT("/Engine/BasicShapes/Sphere.Sphere"), Tree + FVector(0,0,260), FVector(0.72f,0.72f,0.85f), FRotator::ZeroRotator, FLinearColor(0.10f,Random.FRandRange(0.28f,0.43f),0.17f));
    }
}
