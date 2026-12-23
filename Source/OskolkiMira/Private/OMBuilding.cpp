#include "OMBuilding.h"
#include "Components/StaticMeshComponent.h"
#include "UObject/ConstructorHelpers.h"
#include "Materials/MaterialInstanceDynamic.h"

AOMBuilding::AOMBuilding()
{
    PrimaryActorTick.bCanEverTick = true;
    Visual = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("BuildingVisual"));
    SetRootComponent(Visual);
    static ConstructorHelpers::FObjectFinder<UStaticMesh> CubeMesh(TEXT("/Engine/BasicShapes/Cube.Cube"));
    if (CubeMesh.Succeeded()) Visual->SetStaticMesh(CubeMesh.Object);
    Visual->SetCollisionProfileName(TEXT("BlockAll"));
    Visual->SetRelativeScale3D(FVector(1.6f, 1.6f, 1.2f));
}

void AOMBuilding::BeginPlay()
{
    Super::BeginPlay();
    if (Visual)
    {
        DynamicMaterial = Visual->CreateAndSetMaterialInstanceDynamic(0);
        if (bIsPreview) Visual->SetCollisionEnabled(ECollisionEnabled::NoCollision);
    }
}

void AOMBuilding::Tick(float DeltaSeconds)
{
    Super::Tick(DeltaSeconds);
    if (bIsPreview || ProductionInterval <= 0.f || StoredOutput >= StorageCapacity) return;
    ProductionProgress += DeltaSeconds;
    while (ProductionProgress >= ProductionInterval && StoredOutput < StorageCapacity)
    {
        ProductionProgress -= ProductionInterval;
        StoredOutput = FMath::Min(StorageCapacity, StoredOutput + ProductionAmount);
    }
}

void AOMBuilding::SetPreviewValidity(bool bValid)
{
    if (!DynamicMaterial && Visual) DynamicMaterial = Visual->CreateAndSetMaterialInstanceDynamic(0);
    if (DynamicMaterial) DynamicMaterial->SetVectorParameterValue(TEXT("BaseColor"), bValid ? FLinearColor(0.1f, 0.9f, 0.35f, 0.45f) : FLinearColor(0.9f, 0.1f, 0.1f, 0.45f));
    if (Visual)
    {
        Visual->SetCollisionEnabled(ECollisionEnabled::NoCollision);
        Visual->SetRenderCustomDepth(true);
    }
}

void AOMBuilding::ConfirmPlacement()
{
    bIsPreview = false;
    Tags.AddUnique(FName(TEXT("PlacedBuilding")));
    if (Visual)
    {
        Visual->SetCollisionEnabled(ECollisionEnabled::QueryAndPhysics);
        Visual->SetRenderCustomDepth(false);
        Visual->SetRelativeScale3D(FVector(1.6f, 1.6f, 1.2f));
    }
}