<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\Api\V1\ListUsersRequest;
use App\Http\Requests\Api\V1\StoreUserRequest;
use App\Http\Requests\Api\V1\UpdateUserRequest;
use App\Http\Requests\Api\V1\UpdateUserRolesRequest;
use App\Http\Requests\Api\V1\UpdateUserStatusRequest;
use App\Http\Resources\Api\V1\UserResource;
use App\Models\User;
use App\Services\UserService;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

final class UserController extends Controller
{
    public function __construct(
        private readonly UserService $userService,
    ) {}

    /**
     * Liste paginée des utilisateurs avec recherche et filtres.
     */
    public function index(ListUsersRequest $request): JsonResponse
    {
        $paginator = $this->userService->list($request->validated());

        return ApiResponse::paginated(
            paginator: $paginator,
            collection: UserResource::collection($paginator->getCollection()),
        );
    }

    /**
     * Catalogue des rôles et des affectations autorisées pour l'acteur.
     */
    public function roles(Request $request): JsonResponse
    {
        return ApiResponse::success(
            data: $this->userService->roleCatalog($request->user()),
            message: 'Rôles disponibles récupérés avec succès.',
        );
    }

    /**
     * Affiche les détails d'un utilisateur.
     */
    public function show(User $user): JsonResponse
    {
        return ApiResponse::success(
            data: new UserResource($user->load([
                'roles:id,name',
                'roles.permissions:id,name',
                'permissions:id,name',
            ])),
            message: 'Détails de l\'utilisateur récupérés avec succès.',
        );
    }

    /**
     * Crée un compte utilisateur et lui attribue des rôles autorisés.
     */
    public function store(StoreUserRequest $request): JsonResponse
    {
        $user = $this->userService->create(
            data: $request->validated(),
            actor: $request->user(),
            ipAddress: $request->ip(),
        );

        return ApiResponse::success(
            data: new UserResource($user),
            message: 'Utilisateur créé avec succès.',
            status: 201,
        );
    }

    /**
     * Met à jour les informations d'un utilisateur.
     */
    public function update(UpdateUserRequest $request, User $user): JsonResponse
    {
        $updatedUser = $this->userService->update(
            user: $user,
            data: $request->validated(),
            actor: $request->user(),
            ipAddress: $request->ip(),
        );

        return ApiResponse::success(
            data: new UserResource($updatedUser),
            message: 'Utilisateur mis à jour avec succès.',
        );
    }

    /**
     * Remplace les rôles d'un utilisateur.
     */
    public function updateRoles(UpdateUserRolesRequest $request, User $user): JsonResponse
    {
        $updatedUser = $this->userService->updateRoles(
            user: $user,
            roleNames: $request->validated('roles'),
            actor: $request->user(),
            ipAddress: $request->ip(),
        );

        return ApiResponse::success(
            data: new UserResource($updatedUser),
            message: 'Rôles de l\'utilisateur mis à jour avec succès.',
        );
    }

    /**
     * Active ou désactive un compte utilisateur.
     */
    public function updateStatus(UpdateUserStatusRequest $request, User $user): JsonResponse
    {
        $updatedUser = $this->userService->updateStatus(
            user: $user,
            isActive: (bool) $request->validated('is_active'),
            actor: $request->user(),
            ipAddress: $request->ip(),
        );

        return ApiResponse::success(
            data: new UserResource($updatedUser),
            message: $updatedUser->is_active
                ? 'Utilisateur activé avec succès.'
                : 'Utilisateur désactivé avec succès.',
        );
    }
}
