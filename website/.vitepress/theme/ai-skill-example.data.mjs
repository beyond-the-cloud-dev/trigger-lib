import { createMarkdownRenderer } from 'vitepress';

// Both versions of every example were compiled and tested in a scratch org.
// Do the same when you change them.
const examples = [
    {
        library: 'Trigger Lib',
        repo: 'trigger-lib',
        prompt: 'Test that an account becomes Hot when its revenue reaches 1 million.',
        before: `Account customer = new Account(
    Name = 'Acme',
    AnnualRevenue = 500000
);
insert customer;

customer.AnnualRevenue = 1000000;
update customer;

customer = [
    SELECT Rating
    FROM Account
    WHERE Id = :customer.Id
];

Assert.areEqual('Hot', customer.Rating);`,
        after: `// No insert, no update, no query
Account old = new Account(AnnualRevenue = 500000);
Account customer = new Account(AnnualRevenue = 1000000);

TriggerOrchestrator.mock()
    .beforeUpdateFor(AccountRatingPopulator.class)
    .with(customer, old);

TriggerOrchestrator.runTestFor(new AccountRatingPopulator());

Assert.areEqual('Hot', customer.Rating);`
    }
];

export default {
    async load() {
        const md = await createMarkdownRenderer(process.cwd());
        const highlight = code => md.render('```apex:no-line-numbers\n' + code + '\n```');

        return {
            title: 'Your AI agent can write Trigger Lib code',
            intro: 'Add the free skills, and Claude Code, Cursor, Codex or GitHub Copilot knows the library.',
            examples: examples.map(example => ({
                ...example,
                before: highlight(example.before),
                after: highlight(example.after)
            }))
        };
    }
};
