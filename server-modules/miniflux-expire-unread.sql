UPDATE entries e
SET status = 'read', changed_at = now()
WHERE e.status = 'unread'
  AND e.starred IS FALSE
  AND e.share_code = ''
  AND e.created_at < now() - interval '180 days'
  AND NOT EXISTS (
    SELECT 1 FROM enclosures c
    WHERE c.entry_id = e.id AND c.mime_type LIKE 'audio/%'
  );
