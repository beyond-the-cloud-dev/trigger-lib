---
# https://vitepress.dev/reference/default-theme-home-page
layout: home
description: Apex trigger framework for Salesforce with one role per trigger context, record filtering, declared queries, a unit of work, bypasses and recursion control.

hero:
  name: 'Trigger Lib'
  text: 'Apex Trigger Framework'
  tagline: One small class per concern, run only for the records that qualify.
  actions:
    - theme: brand
      text: Get Started
      link: /1.1.0/introduction
    - theme: alt
      text: Contexts at a Glance
      link: /1.1.0/contexts
    - theme: alt
      text: Unit of Work
      link: /1.1.0/guide/unit-of-work
    - theme: alt
      text: Testing
      link: /1.1.0/guide/testing

features:
  - title: One Orchestrator per Object
    details: List each context's handlers in plain Apex, in run order.
    link: /1.1.0/guide/orchestrator
  - title: One Role per Context
    details: Populator, Validator, Writer or Dispatcher, each acting only on the records its predicate picks.
    link: /1.1.0/contexts
  - title: Declared Queries
    details: Declare parent fields and related records, and the library loads them in bulk, with no SOQL in your handler.
    link: /1.1.0/guide/queries
  - title: Unit of Work
    details: Writers register DML, committed once after the last handler by default.
    link: /1.1.0/guide/unit-of-work
  - title: Bypasses and Recursion Control
    details: Switch handlers off in Apex or custom metadata, and cap recursion on update.
    link: /1.1.0/guide/bypasses
  - title: Unit Tests Without DML
    details: Run handlers in a mocked trigger context, with no trigger and no DML.
    link: /1.1.0/guide/testing
---

