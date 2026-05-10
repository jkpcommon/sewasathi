<?php

namespace App\Console\Commands;

use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;
use Symfony\Component\DomCrawler\Crawler;

class ScrapeKnowledgeBase extends Command
{
    protected $signature = 'scrape:knowledge-base';
    protected $description = 'Scrape content from URLs in knowledge_base table and populate data_text';

    public function handle()
    {
        $this->info('Starting to scrape knowledge base URLs...');

        $records = DB::table('knowledge_base')
            ->whereNotNull('data_link')
            ->where('data_link', '!=', '')
            ->where(function ($query) {
                $query->whereNull('data_text')
                    ->orWhere('data_text', '');
            })
            ->get();

        if ($records->isEmpty()) {
            $this->warn('No URLs to scrape found.');
            return;
        }

        $this->info("Found {$records->count()} URLs to process.");

        foreach ($records as $record) {
            try {
                $this->info("Scraping: {$record->data_link}");
                
                $content = $this->scrapeUrl($record->data_link);
                
                if ($content) {
                    DB::table('knowledge_base')
                        ->where('data_id', $record->data_id)
                        ->update(['data_text' => $content]);
                    
                    $this->line("✓ Successfully scraped and saved content");
                } else {
                    $this->warn("✗ Could not extract content from URL");
                }
            } catch (\Exception $e) {
                $this->error("Error scraping {$record->data_link}: " . $e->getMessage());
            }

            // Add delay to be respectful to servers
            sleep(2);
        }

        $this->info('Scraping completed!');
    }

    private function scrapeUrl($url)
    {
        try {
            $html = @file_get_contents($url);
            
            if (!$html) {
                return null;
            }

            // Remove script and style elements
            $html = preg_replace('/<script\b[^<]*(?:(?!<\/script>)<[^<]*)*<\/script>/i', '', $html);
            $html = preg_replace('/<style\b[^<]*(?:(?!<\/style>)<[^<]*)*<\/style>/i', '', $html);

            // Extract text from HTML elements
            $text = strip_tags($html);
            
            // Clean up whitespace
            $text = preg_replace('/\s+/', ' ', $text);
            $text = trim($text);

            // Return first 5000 characters to avoid excessive storage
            return substr($text, 0, 5000);
        } catch (\Exception $e) {
            return null;
        }
    }
}
