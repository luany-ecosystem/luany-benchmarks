<?php

namespace App\Controller;

use Doctrine\DBAL\Connection;
use Symfony\Bundle\FrameworkBundle\Controller\AbstractController;
use Symfony\Component\HttpFoundation\JsonResponse;
use Symfony\Component\HttpFoundation\Response;
use Symfony\Component\Routing\Attribute\Route;

class BenchController extends AbstractController
{
    #[Route('/json')]
    public function jsonAction(): JsonResponse
    {
        return new JsonResponse(['message' => 'Hello, World!']);
    }

    #[Route('/db')]
    public function dbAction(Connection $db): JsonResponse
    {
        return new JsonResponse($db->fetchAssociative('SELECT * FROM items WHERE id = ?', [random_int(1, 10000)]));
    }

    #[Route('/view')]
    public function viewAction(Connection $db): Response
    {
        $items = $db->createQueryBuilder()->select('*')->from('items')->where('id >= ?')->setParameter(0, random_int(1, 9990))
            ->orderBy('id')->setMaxResults(10)->executeQuery()->fetchAllAssociative();

        return $this->render('bench.html.twig', ['items' => $items]);
    }
}
